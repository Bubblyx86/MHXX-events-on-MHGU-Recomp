/* MHXX Event Restoration: a read-only, virtual DLC catalogue for MHGU 1.4.
 * Uses Forge's normal mod loader. Never opens, writes or patches a save file.
 * The native event archive loader receives a stack-local copy of its manager;
 * only that copy points at the mod's immutable downloaded-quest records.
 */
typedef unsigned char u8;
typedef unsigned short u16;
typedef unsigned int u32;
typedef unsigned long long u64;
typedef long long i64;
typedef _Bool bool;
#define EXPORT __attribute__((visibility("default")))
#define QUESTS 15u
#define SLOT_BYTES 0x1c00u
#define SLOTS 160u
#define MANAGER_BYTES 0xfacu
#define EVENT_FLAGS 0xf88u
#define EVENT_POINTER 0xfa8u

extern u32 forge_mem_getMainTextAddr(void);
typedef struct { u32 words[6]; } Hook;
extern Hook forge_hook_create(void *, void *, void **);
extern void igTextUnformatted(const char *, const char *);
extern void igPushTextWrapPos(float);
extern void igPopTextWrapPos(void);
extern void igSeparator(void);
extern bool igTreeNode_Str(const char *);
extern void igTreePop(void);
extern u32 open_file(u32 *, const char *, int) __asm__("_ZN2nn2fs8OpenFileEPNS0_10FileHandleEPKci");
extern u32 get_file_size(i64 *, u32) __asm__("_ZN2nn2fs11GetFileSizeEPxNS0_10FileHandleE");
extern u32 read_file(u32, i64, void *, u32) __asm__("_ZN2nn2fs8ReadFileENS0_10FileHandleExPvj");
extern void close_file(u32) __asm__("_ZN2nn2fs9CloseFileENS0_10FileHandleE");
#include "catalogue.h"
#include "fingerprints.h"

static u8 records[SLOTS * SLOT_BYTES] __attribute__((aligned(16)));
static u32 (*original_archive)(const void *, u32);
static bool ready, enabled = 1;
static const char *status = "Not initialized.";
static const char prefix[] = "app:/nativeNX/plugins/mhxx_event_restoration/";

void *memcpy(void *to, const void *from, u32 n) {
    u8 *d = to; const u8 *s = from;
    for (u32 i = 0; i < n; ++i) d[i] = s[i];
    return to;
}
void __aeabi_memcpy(void *d, const void *s, u32 n) { memcpy(d,s,n); }
void __aeabi_memcpy4(void *d, const void *s, u32 n) { memcpy(d,s,n); }
void __aeabi_memcpy8(void *d, const void *s, u32 n) { memcpy(d,s,n); }
static u32 read32(const u8 *p) { return p[0] | (u32)p[1]<<8 | (u32)p[2]<<16 | (u32)p[3]<<24; }
static void write32(u8 *p, u32 v) { for (u32 i=0;i<4;i++) p[i]=(u8)(v>>(i*8)); }
static int owned(u32 id) {
    for (u32 i = 0; i < QUESTS; ++i) if (catalogue[i][0] == id) return (int)i;
    return -1;
}
static u32 crc32(const u8 *p, u32 n) {
    u32 c=~0u;
    for (u32 i=0;i<n;i++) { c^=p[i]; for(u32 j=0;j<8;j++) c=(c>>1)^(0xedb88320u & (0u-(c&1u))); }
    return ~c;
}
static bool load(const char *name, void *data, u32 cap, u32 *length) {
    char path[144]; u32 p=0, f=0; i64 size=0;
    while (prefix[p]) { path[p]=prefix[p];p++; }
    for(u32 i=0;name[i] && p+1<sizeof(path);i++) path[p++]=name[i];
    path[p]=0;
    if(open_file(&f,path,1)) return 0;
    bool ok=!get_file_size(&size,f) && size>0 && (u64)size<=cap;
    if(ok) ok=!read_file(f,0,data,(u32)size);
    close_file(f);
    if(ok) *length=(u32)size;
    return ok;
}
static bool same(const char *a, const char *b) {
    u32 i=0; while(a[i] && a[i]==b[i]) i++; return a[i]==b[i];
}
static bool settings(void) {
    char buf[1025]; u32 n=0;
    if(!load("settings.ini",buf,1024,&n)) return 0;
    buf[n]=0;
    bool section=0, seen=0;
    for(u32 at=0;at<n;) {
        char line[160];u32 k=0;
        while(at<n && buf[at]!='\n') { if(k+1>=sizeof(line))return 0; line[k++]=buf[at++]; }
        if(at<n)at++;
        line[k]=0;
        while(k && (line[k-1]=='\r'||line[k-1]==' '||line[k-1]=='\t'))line[--k]=0;
        char *s=line;while(*s==' '||*s=='\t')s++;
        if(!*s||*s==';'||*s=='#')continue;
        if(*s=='[') {section=same(s,"[Quests]");continue;}
        if(!section)continue;
        char key[64];u32 j=0;
        while(*s && *s!='=' && j+1<sizeof(key)) key[j++]=*s++;
        if(*s!='=')return 0;
        while(j && (key[j-1]==' '||key[j-1]=='\t'))j--;
        key[j]=0;s++;while(*s==' '||*s=='\t')s++;
        if(!same(key,"Enabled"))return 0;
        if(seen)return 0;
        seen=1;
        if(same(s,"true")||same(s,"1")||same(s,"On"))enabled=1;
        else if(same(s,"false")||same(s,"0")||same(s,"Off"))enabled=0;
        else return 0;
    }
    return seen;
}

/* No writes through manager. Other events delegate with the exact original
 * pointer. The native loader owns/deserializes/releases all returned archives.
 * Our records remain immutable for the entire plugin lifetime, also if that
 * deserializer keeps its memory stream alive beyond this call.
 */
static u32 archive(const void *manager, u32 id) {
    if(owned(id)<0) return original_archive(manager,id);
    if(!ready || !manager) return 0;
    if(!enabled)return original_archive(manager,id);
    u8 shadow[MANAGER_BYTES] __attribute__((aligned(16)));
    memcpy(shadow,manager,sizeof(shadow));
    write32(shadow+EVENT_POINTER,(u32)records);
    for(u32 i=0;i<QUESTS;i++) {
        u32 bit=catalogue[i][1]-637u;
        shadow[EVENT_FLAGS+(bit>>3)]|=(u8)(1u<<(bit&7));
    }
    return original_archive(shadow,id);
}
EXPORT void forge_onLoad(u8 *params) {
    /* These fields describe the required Forge API, not our mod version. */
    ((u16 *)params)[0]=1;((u16 *)params)[1]=5;((u16 *)params)[2]=1;
    const char *s="MHXX Event Restoration 2.0.0";
    for(u32 i=0;;i++){params[6+i]=(u8)s[i];if(!s[i])break;}
}
EXPORT void forge_onInit(void) {
    u32 base=forge_mem_getMainTextAddr();
    for(u32 i=0;i<sizeof(fingerprints)/sizeof(fingerprints[0]);i++) {
        if(*(const volatile u32 *)(base+fingerprints[i][0])!=fingerprints[i][1]) {
            status="Unsupported MHGU executable or conflicting loader patch. Quests were not enabled.";return;
        }
    }
    if(!settings()){status="Invalid or missing settings.ini. Quests were not enabled.";return;}
    for(u32 i=0;i<QUESTS;i++) {
        char name[32]="quests/0000000.bin";u32 id=catalogue[i][0],n=0;
        for(int p=13;p>=7;p--){name[p]='0'+id%10;id/=10;}
        u8 *dst=records+i*SLOT_BYTES;
        if(!load(name,dst,SLOT_BYTES,&n) || n<20 || n>SLOT_BYTES ||
           read32(dst)!=catalogue[i][0] || read32(dst+4)+8!=n ||
           read32(dst+8)!=0x00435241u || dst[12]!=17 || dst[13]!=0 ||
           crc32(dst,n)!=catalogue[i][2]) {
            status="Missing or damaged quest records. Quests were not enabled.";return;
        }
    }
    Hook hook=forge_hook_create((void *)(base+0x3a2c0u),(void *)archive,(void **)&original_archive);
    if(!hook.words[2] || !original_archive){status="Could not hook the native event loader.";return;}
    ready=1;
    status=enabled?"15 MHXX events loaded through a virtual catalogue. No save files are edited.":
        "Virtual quests disabled. Previously installed permanent quests still load normally.";
}
EXPORT void forge_onImGuiRender(void) {
    igPushTextWrapPos(0);
    igTextUnformatted(status,0);
    igSeparator();
    if(igTreeNode_Str("Configuration and removal")) {
        igTextUnformatted("Configure virtual quests in this mod's romfs/nativeNX/plugins/mhxx_event_restoration/settings.ini",0);
        igTextUnformatted("Disable/remove this mod: F1 > Mods, Save, then restart. Unequip restored equipment first.",0);
        igTextUnformatted("Crafted equipment stays in your save. Its base-game names return when the mod is removed, commonly DUMMY.",0);
        igTreePop();
    }
    if(igTreeNode_Str("Permanent quests and old installer saves")) {
        igTextUnformatted("Optional: use the separate Permanent Quest Manager while MHGURecomp is closed.",0);
        igTextUnformatted("It can install or remove only these 15 quests and creates verified save backups first.",0);
        igTextUnformatted("Normal mod use does not require the manager. Old installer records need one explicit removal before they become temporary.",0);
        igTextUnformatted("Permanently installed quests remain when this mod is removed. Crafted equipment is never deleted by the manager.",0);
        igTreePop();
    }
    igPopTextWrapPos();
}
