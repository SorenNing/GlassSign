#import "GSStore.h"

@implementation GSStore
+ (instancetype)shared { static GSStore *s; static dispatch_once_t t; dispatch_once(&t, ^{ s = [GSStore new]; }); return s; }
+ (NSString *)newId { return NSUUID.UUID.UUIDString; }

- (NSString *)dir:(NSString *)sub {
    NSString *base = [NSSearchPathForDirectoriesInDomains(NSDocumentDirectory, NSUserDomainMask, YES).firstObject
                      stringByAppendingPathComponent:@"GlassSign"];
    NSString *dir = sub ? [base stringByAppendingPathComponent:sub] : base;
    [NSFileManager.defaultManager createDirectoryAtPath:dir withIntermediateDirectories:YES attributes:nil error:nil];
    return dir;
}
- (NSString *)certDir:(NSString *)certId { return [self dir:[@"certs" stringByAppendingPathComponent:certId]]; }

- (NSArray *)loadJSON:(NSString *)name {
    NSData *d = [NSData dataWithContentsOfFile:[[self dir:nil] stringByAppendingPathComponent:name]];
    id v = d ? [NSJSONSerialization JSONObjectWithData:d options:0 error:nil] : nil;
    return [v isKindOfClass:NSArray.class] ? v : @[];
}
- (void)saveJSON:(id)obj name:(NSString *)name {
    NSData *d = [NSJSONSerialization dataWithJSONObject:obj options:NSJSONWritingPrettyPrinted error:nil];
    [d writeToFile:[[self dir:nil] stringByAppendingPathComponent:name] atomically:YES];
}
- (NSArray<NSDictionary *> *)certs { return [self loadJSON:@"certs.json"]; }
- (void)saveCerts:(NSArray<NSDictionary *> *)certs { [self saveJSON:certs name:@"certs.json"]; }
- (NSArray<NSDictionary *> *)library { return [self loadJSON:@"library.json"]; }
- (void)saveLibrary:(NSArray<NSDictionary *> *)items { [self saveJSON:items name:@"library.json"]; }
- (NSArray<NSDictionary *> *)records { return [self loadJSON:@"records.json"]; }
- (void)saveRecords:(NSArray<NSDictionary *> *)items { [self saveJSON:items name:@"records.json"]; }
- (void)addRecord:(NSDictionary *)record {
    NSMutableArray *r = [[self records] mutableCopy];
    [r insertObject:record atIndex:0];
    [self saveRecords:r];
}
- (NSDictionary *)currentCert {
    NSString *cid = [NSUserDefaults.standardUserDefaults stringForKey:@"GSCurrentCertId"];
    for (NSDictionary *c in [self certs]) if ([c[@"id"] isEqual:cid]) return c;
    return [self certs].firstObject;
}
- (void)setCurrentCertId:(NSString *)certId {
    [NSUserDefaults.standardUserDefaults setObject:certId forKey:@"GSCurrentCertId"];
}

+ (NSDictionary *)parseProvisionAtPath:(NSString *)path {
    NSData *data = [NSData dataWithContentsOfFile:path];
    if (!data) return nil;
    // .mobileprovision 是 CMS 签名包裹的 plist，截取 <?xml ... </plist> 段
    NSData *startMark = [@"<?xml" dataUsingEncoding:NSUTF8StringEncoding];
    NSData *endMark = [@"</plist>" dataUsingEncoding:NSUTF8StringEncoding];
    NSRange s = [data rangeOfData:startMark options:0 range:NSMakeRange(0, data.length)];
    NSRange e = [data rangeOfData:endMark options:NSDataSearchBackwards range:NSMakeRange(0, data.length)];
    if (s.location == NSNotFound || e.location == NSNotFound) return nil;
    NSData *plistData = [data subdataWithRange:NSMakeRange(s.location, e.location + e.length - s.location)];
    NSDictionary *plist = [NSPropertyListSerialization propertyListWithData:plistData
        options:NSPropertyListImmutable format:nil error:nil];
    if (![plist isKindOfClass:NSDictionary.class]) return nil;
    NSMutableDictionary *out = [NSMutableDictionary dictionary];
    NSDate *exp = plist[@"ExpirationDate"];
    if ([exp isKindOfClass:NSDate.class]) {
        out[@"expires"] = [[NSISO8601DateFormatter new] stringFromDate:exp] ?: @"";
        out[@"expiresDate"] = exp;
    }
    if (plist[@"TeamName"]) out[@"team"] = plist[@"TeamName"];
    if (plist[@"Name"]) out[@"provName"] = plist[@"Name"];
    NSString *appId = plist[@"Entitlements"][@"application-identifier"];
    if (appId) out[@"appId"] = appId;
    return out;
}
@end
