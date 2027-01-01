// GSStore.h - 玻璃签数据层：证书库 / IPA 库 / 已签记录，全部存在 Documents/GlassSign。
#import <Foundation/Foundation.h>
NS_ASSUME_NONNULL_BEGIN

@interface GSStore : NSObject
+ (instancetype)shared;
- (NSString *)dir:(nullable NSString *)sub;          // Documents/GlassSign[/sub]，自动建
// 证书：一套 = {id, name, p12(文件名), prov(文件名), appId, team, expires(ISO8601)}
- (NSArray<NSDictionary *> *)certs;
- (void)saveCerts:(NSArray<NSDictionary *> *)certs;
- (nullable NSDictionary *)currentCert;
- (void)setCurrentCertId:(nullable NSString *)certId;
- (NSString *)certDir:(NSString *)certId;
// IPA 库：{id, file, name, bundleId, version, icon(文件名，可空), added}
- (NSArray<NSDictionary *> *)library;
- (void)saveLibrary:(NSArray<NSDictionary *> *)items;
// 已签记录：{id, file, name, bundleId, version, certName, date}
- (NSArray<NSDictionary *> *)records;
- (void)saveRecords:(NSArray<NSDictionary *> *)items;
- (void)addRecord:(NSDictionary *)record;
+ (NSString *)newId;
// 解析 .mobileprovision（CMS 包裹的 plist），取 ExpirationDate / TeamName / application-identifier
+ (nullable NSDictionary *)parseProvisionAtPath:(NSString *)path;
@end
NS_ASSUME_NONNULL_END
