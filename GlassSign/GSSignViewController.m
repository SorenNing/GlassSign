// GSSignViewController.m - 签名页：选 IPA、选证书、签名选项、签名/安装/导出。
#import "GSViewControllers.h"
#import "GSStore.h"
#import "GSGlass.h"
#import "GSZip.h"
#import "GSInstall.h"
#import <UniformTypeIdentifiers/UniformTypeIdentifiers.h>
#import "GlassSign-Swift.h"   // GSSigner

@interface GSSignViewController () <UIDocumentPickerDelegate>
@property (nonatomic) UILabel *ipaLabel, *certLabel, *dylibLabel, *statusLabel;
@property (nonatomic) UIImageView *iconView;
@property (nonatomic) UITextField *passwordField, *bundleIdField, *nameField, *versionField, *minOSField;
@property (nonatomic) UISwitch *removePluginsSwitch, *removeWatchSwitch;
@property (nonatomic) NSString *ipaPath, *signedPath;
@property (nonatomic) NSMutableArray<NSString *> *dylibPaths;
@property (nonatomic) NSDictionary *ipaInfo;
@property (nonatomic) NSInteger picking;   // 0 ipa, 1 dylib
@end

@implementation GSSignViewController
- (void)viewDidLoad {
    [super viewDidLoad];
    self.title = @"玻璃签";
    [GSGlass applyBackgroundToView:self.view];
    self.dylibPaths = [NSMutableArray array];
    UIScrollView *scroll = [UIScrollView new];
    scroll.translatesAutoresizingMaskIntoConstraints = NO;
    [self.view addSubview:scroll];
    UIStackView *stack = [UIStackView new];
    stack.axis = UILayoutConstraintAxisVertical; stack.spacing = 14;
    stack.translatesAutoresizingMaskIntoConstraints = NO;
    [scroll addSubview:stack];
    [NSLayoutConstraint activateConstraints:@[
        [scroll.topAnchor constraintEqualToAnchor:self.view.safeAreaLayoutGuide.topAnchor],
        [scroll.bottomAnchor constraintEqualToAnchor:self.view.safeAreaLayoutGuide.bottomAnchor],
        [scroll.leadingAnchor constraintEqualToAnchor:self.view.leadingAnchor],
        [scroll.trailingAnchor constraintEqualToAnchor:self.view.trailingAnchor],
        [stack.topAnchor constraintEqualToAnchor:scroll.topAnchor constant:16],
        [stack.bottomAnchor constraintEqualToAnchor:scroll.bottomAnchor constant:-16],
        [stack.leadingAnchor constraintEqualToAnchor:scroll.leadingAnchor constant:16],
        [stack.trailingAnchor constraintEqualToAnchor:scroll.trailingAnchor constant:-16],
        [stack.widthAnchor constraintEqualToAnchor:scroll.widthAnchor constant:-32],
    ]];
    [stack addArrangedSubview:[self cardWithViews:@[
        [GSGlass label:@"用你自己的证书签名安装 IPA。证书和 IPA 都只存在手机里，不上传。" size:13 weight:UIFontWeightRegular],
    ]]];
    self.iconView = [UIImageView new];
    self.iconView.contentMode = UIViewContentModeScaleAspectFit;
    [self.iconView.heightAnchor constraintEqualToConstant:72].active = YES;
    self.ipaLabel = [GSGlass label:@"还没导入 IPA" size:15 weight:UIFontWeightMedium];
    [stack addArrangedSubview:[self cardWithViews:@[
        self.iconView, self.ipaLabel,
        [GSGlass glassButton:@"导入 IPA" target:self action:@selector(pickIPA)],
    ]]];
    self.certLabel = [GSGlass label:@"" size:15 weight:UIFontWeightMedium];
    self.passwordField = [GSGlass field:@"证书密码（不保存）" secure:YES];
    [stack addArrangedSubview:[self cardWithViews:@[
        [GSGlass label:@"签名证书" size:15 weight:UIFontWeightSemibold],
        self.certLabel, self.passwordField,
    ]]];
    self.bundleIdField = [GSGlass field:@"改 Bundle ID（留空不改）" secure:NO];
    self.nameField = [GSGlass field:@"改应用名称（留空不改）" secure:NO];
    self.versionField = [GSGlass field:@"改版本号（留空不改）" secure:NO];
    self.minOSField = [GSGlass field:@"最低系统版本，如 15.0（留空不改）" secure:NO];
    self.removePluginsSwitch = [UISwitch new];
    self.removeWatchSwitch = [UISwitch new];
    self.dylibLabel = [GSGlass label:@"不注入插件（可选，可多选）" size:14 weight:UIFontWeightRegular];
    [stack addArrangedSubview:[self cardWithViews:@[
        [GSGlass label:@"签名选项" size:15 weight:UIFontWeightSemibold],
        self.bundleIdField, self.nameField, self.versionField, self.minOSField,
        [self switchRow:@"移除插件（PlugIns/.appex）" sw:self.removePluginsSwitch],
        [self switchRow:@"移除手表应用（Watch）" sw:self.removeWatchSwitch],
        self.dylibLabel,
        [GSGlass glassButton:@"导入要注入的 dylib" target:self action:@selector(pickDylib)],
        [GSGlass glassButton:@"清空注入列表" target:self action:@selector(clearDylibs)],
    ]]];
    [stack addArrangedSubview:[GSGlass glassButton:@"签名" target:self action:@selector(sign)]];
    [stack addArrangedSubview:[GSGlass glassButton:@"签名并安装到手机" target:self action:@selector(signAndInstall)]];
    [stack addArrangedSubview:[GSGlass glassButton:@"导出签名好的 IPA" target:self action:@selector(exportSigned)]];
    self.statusLabel = [GSGlass label:@"" size:13 weight:UIFontWeightRegular];
    [stack addArrangedSubview:self.statusLabel];
}
- (UIView *)cardWithViews:(NSArray<UIView *> *)views {
    UIView *card = [GSGlass glassCard];
    UIStackView *s = [UIStackView new];
    s.axis = UILayoutConstraintAxisVertical; s.spacing = 12;
    s.translatesAutoresizingMaskIntoConstraints = NO;
    [[GSGlass contentViewOfCard:card] addSubview:s];
    [NSLayoutConstraint activateConstraints:@[
        [s.topAnchor constraintEqualToAnchor:card.topAnchor constant:16],
        [s.bottomAnchor constraintEqualToAnchor:card.bottomAnchor constant:-16],
        [s.leadingAnchor constraintEqualToAnchor:card.leadingAnchor constant:16],
        [s.trailingAnchor constraintEqualToAnchor:card.trailingAnchor constant:-16],
    ]];
    for (UIView *v in views) [s addArrangedSubview:v];
    return card;
}
- (UIView *)switchRow:(NSString *)title sw:(UISwitch *)sw {
    UIStackView *row = [UIStackView new];
    row.axis = UILayoutConstraintAxisHorizontal; row.spacing = 12;
    row.alignment = UIStackViewAlignmentCenter;
    UILabel *l = [GSGlass label:title size:15 weight:UIFontWeightRegular];
    [row addArrangedSubview:l];
    [row addArrangedSubview:[UIView new]];
    [row addArrangedSubview:sw];
    return row;
}
- (void)viewWillAppear:(BOOL)animated {
    [super viewWillAppear:animated];
    [self refreshCertLabel];
}
- (void)viewDidLayoutSubviews {
    [super viewDidLayoutSubviews];
    for (CALayer *l in self.view.layer.sublayers)
        if ([l.name isEqual:@"GSGradient"]) l.frame = self.view.bounds;
}
- (void)status:(NSString *)text { dispatch_async(dispatch_get_main_queue(), ^{ self.statusLabel.text = text; }); }
- (void)refreshCertLabel {
    NSDictionary *cert = GSStore.shared.currentCert;
    if (!cert) { self.certLabel.text = @"还没导入证书，去「证书」页导入"; return; }
    NSString *exp = cert[@"expires"] ?: @"";
    NSString *warn = @"";
    NSDate *expDate = exp.length ? [[NSISO8601DateFormatter new] dateFromString:exp] : nil;
    if (expDate) {
        NSInteger days = (NSInteger)([expDate timeIntervalSinceNow] / 86400);
        warn = days < 0 ? @"（已过期！）" : [NSString stringWithFormat:@"（还剩 %ld 天）", (long)days];
    }
    self.certLabel.text = [NSString stringWithFormat:@"当前证书：%@%@\n%@",
        cert[@"name"] ?: @"未命名", warn, cert[@"appId"] ?: @""];
}

// ---------- 导入 ----------
- (void)pickIPA { [self pick:0 ext:@"ipa"]; }
- (void)pickDylib { [self pick:1 ext:@"dylib"]; }
- (void)pick:(NSInteger)kind ext:(NSString *)ext {
    self.picking = kind;
    UTType *type = [UTType typeWithFilenameExtension:ext] ?: UTTypeData;
    UIDocumentPickerViewController *picker =
        [[UIDocumentPickerViewController alloc] initForOpeningContentTypes:@[type, UTTypeData] asCopy:YES];
    picker.delegate = self;
    picker.allowsMultipleSelection = (kind == 1);
    [self presentViewController:picker animated:YES completion:nil];
}
- (void)documentPicker:(UIDocumentPickerViewController *)controller didPickDocumentsAtURLs:(NSArray<NSURL *> *)urls {
    for (NSURL *url in urls) {
        NSString *sub = self.picking == 0 ? @"ipa" : @"dylib";
        NSString *dst = [[GSStore.shared dir:sub] stringByAppendingPathComponent:url.lastPathComponent];
        [NSFileManager.defaultManager removeItemAtPath:dst error:nil];
        NSError *err = nil;
        if (![NSFileManager.defaultManager copyItemAtPath:url.path toPath:dst error:&err]) {
            [self status:[NSString stringWithFormat:@"导入失败：%@", err.localizedDescription]]; continue;
        }
        if (self.picking == 0) { self.ipaPath = dst; [self parseIPA]; }
        else [self.dylibPaths addObject:dst];
    }
    if (self.picking == 1 && self.dylibPaths.count)
        self.dylibLabel.text = [NSString stringWithFormat:@"注入 %lu 个：%@",
            (unsigned long)self.dylibPaths.count,
            [[self.dylibPaths valueForKey:@"lastPathComponent"] componentsJoinedByString:@"、"]];
}
- (void)clearDylibs {
    [self.dylibPaths removeAllObjects];
    self.dylibLabel.text = @"不注入插件（可选，可多选）";
}
- (void)useLibraryItem:(NSDictionary *)item {
    self.ipaPath = [[GSStore.shared dir:@"ipa"] stringByAppendingPathComponent:item[@"file"]];
    [self parseIPA];
}
- (void)parseIPA {
    [self status:@"正在读取 IPA…"];
    NSString *path = self.ipaPath;
    dispatch_async(dispatch_get_global_queue(QOS_CLASS_USER_INITIATED, 0), ^{
        NSString *work = [[GSStore.shared dir:@"work"] stringByAppendingPathComponent:@"preview"];
        [NSFileManager.defaultManager removeItemAtPath:work error:nil];
        NSError *err = nil;
        if (![GSZip extractZipAtPath:path toDirectory:work error:&err]) {
            [self status:[NSString stringWithFormat:@"读取 IPA 失败：%@", err.localizedDescription]]; return;
        }
        NSString *app = [self findAppIn:work];
        NSDictionary *info = app ? [NSDictionary dictionaryWithContentsOfFile:[app stringByAppendingPathComponent:@"Info.plist"]] : nil;
        if (!info) { [self status:@"IPA 里找不到应用信息"]; return; }
        NSString *name = info[@"CFBundleDisplayName"] ?: info[@"CFBundleName"] ?: path.lastPathComponent;
        self.ipaInfo = @{@"name": name,
                         @"bundleId": info[@"CFBundleIdentifier"] ?: @"",
                         @"version": info[@"CFBundleShortVersionString"] ?: info[@"CFBundleVersion"] ?: @"1.0"};
        UIImage *icon = nil;
        for (NSString *f in [NSFileManager.defaultManager contentsOfDirectoryAtPath:app error:nil])
            if ([f hasPrefix:@"AppIcon"] && [f hasSuffix:@".png"]) { icon = [UIImage imageWithContentsOfFile:[app stringByAppendingPathComponent:f]]; if (icon) break; }
        dispatch_async(dispatch_get_main_queue(), ^{
            self.ipaLabel.text = [NSString stringWithFormat:@"%@\n%@ · 版本 %@", name, self.ipaInfo[@"bundleId"], self.ipaInfo[@"version"]];
            self.iconView.image = icon;
            self.statusLabel.text = @"IPA 已导入，选好证书就能签名";
        });
    });
}
- (NSString *)findAppIn:(NSString *)work {
    NSString *payload = [work stringByAppendingPathComponent:@"Payload"];
    for (NSString *f in [NSFileManager.defaultManager contentsOfDirectoryAtPath:payload error:nil])
        if ([f hasSuffix:@".app"]) return [payload stringByAppendingPathComponent:f];
    return nil;
}

// ---------- 签名 ----------
- (void)sign { [self signThenInstall:NO]; }
- (void)signAndInstall { [self signThenInstall:YES]; }
- (void)signThenInstall:(BOOL)install {
    if (!self.ipaPath) { [self status:@"先导入 IPA"]; return; }
    NSDictionary *cert = GSStore.shared.currentCert;
    if (!cert) { [self status:@"先去「证书」页导入证书"]; return; }
    NSString *certDir = [GSStore.shared certDir:cert[@"id"]];
    NSString *p12 = [certDir stringByAppendingPathComponent:cert[@"p12"]];
    NSString *prov = [certDir stringByAppendingPathComponent:cert[@"prov"]];
    NSString *password = self.passwordField.text ?: @"";
    NSString *newBundleId = [self.bundleIdField.text stringByTrimmingCharactersInSet:NSCharacterSet.whitespaceCharacterSet];
    NSString *newName = [self.nameField.text stringByTrimmingCharactersInSet:NSCharacterSet.whitespaceCharacterSet];
    NSString *newVersion = [self.versionField.text stringByTrimmingCharactersInSet:NSCharacterSet.whitespaceCharacterSet];
    NSString *newMinOS = [self.minOSField.text stringByTrimmingCharactersInSet:NSCharacterSet.whitespaceCharacterSet];
    BOOL removePlugins = self.removePluginsSwitch.isOn;
    BOOL removeWatch = self.removeWatchSwitch.isOn;
    NSArray<NSString *> *dylibs = [self.dylibPaths copy];
    [self status:@"正在签名，稍等…"];
    dispatch_async(dispatch_get_global_queue(QOS_CLASS_USER_INITIATED, 0), ^{
        NSString *work = [[GSStore.shared dir:@"work"] stringByAppendingPathComponent:@"signing"];
        [NSFileManager.defaultManager removeItemAtPath:work error:nil];
        NSError *err = nil;
        if (![GSZip extractZipAtPath:self.ipaPath toDirectory:work error:&err]) {
            [self status:[NSString stringWithFormat:@"解包失败：%@", err.localizedDescription]]; return;
        }
        NSString *app = [self findAppIn:work];
        if (!app) { [self status:@"IPA 里找不到 .app"]; return; }
        // 签名选项：改 Info.plist
        NSString *plistPath = [app stringByAppendingPathComponent:@"Info.plist"];
        NSMutableDictionary *info = [[NSDictionary dictionaryWithContentsOfFile:plistPath] mutableCopy];
        if (!info) { [self status:@"读不到应用 Info.plist"]; return; }
        if (newBundleId.length) info[@"CFBundleIdentifier"] = newBundleId;
        if (newName.length) { info[@"CFBundleDisplayName"] = newName; info[@"CFBundleName"] = newName; }
        if (newVersion.length) { info[@"CFBundleShortVersionString"] = newVersion; info[@"CFBundleVersion"] = newVersion; }
        if (newMinOS.length) info[@"MinimumOSVersion"] = newMinOS;
        [info writeToFile:plistPath atomically:YES];
        if (removePlugins)
            [NSFileManager.defaultManager removeItemAtPath:[app stringByAppendingPathComponent:@"PlugIns"] error:nil];
        if (removeWatch)
            [NSFileManager.defaultManager removeItemAtPath:[app stringByAppendingPathComponent:@"Watch"] error:nil];
        for (NSString *dylib in dylibs) {
            NSString *msg = [GSSigner injectDylib:dylib intoAppAtPath:app];
            if (msg) { [self status:msg]; return; }
        }
        NSString *finalName = newName.length ? newName : (self.ipaInfo[@"name"] ?: @"应用");
        NSString *finalBundleId = newBundleId.length ? newBundleId : (self.ipaInfo[@"bundleId"] ?: @"");
        NSString *finalVersion = newVersion.length ? newVersion : (self.ipaInfo[@"version"] ?: @"1.0");
        [GSSigner signAppAtPath:app provisionPath:prov p12Path:p12
                   p12Password:password completion:^(BOOL ok, NSString *msg) {
            if (!ok) { [self status:[NSString stringWithFormat:@"签名失败：%@", msg ?: @"证书或密码不对"]]; return; }
            NSString *outName = [NSString stringWithFormat:@"%@-签名.ipa",
                [self.ipaPath.lastPathComponent stringByDeletingPathExtension]];
            NSString *out = [[GSStore.shared dir:@"signed"] stringByAppendingPathComponent:outName];
            NSError *zipErr = nil;
            if (![GSZip zipDirectory:work toPath:out error:&zipErr]) {
                [self status:[NSString stringWithFormat:@"打包失败：%@", zipErr.localizedDescription]]; return;
            }
            self.signedPath = out;
            self.ipaInfo = @{@"name": finalName, @"bundleId": finalBundleId, @"version": finalVersion};
            [GSStore.shared addRecord:@{
                @"id": [GSStore newId], @"file": outName, @"name": finalName,
                @"bundleId": finalBundleId, @"version": finalVersion,
                @"certName": cert[@"name"] ?: @"",
                @"date": [[NSISO8601DateFormatter new] stringFromDate:[NSDate date]] ?: @"",
            }];
            [self status:@"签名好了"];
            if (install) dispatch_async(dispatch_get_main_queue(), ^{
                [GSInstall installIPAAtPath:out name:finalName bundleId:finalBundleId
                                    version:finalVersion fromViewController:self];
                [self status:@"已唤起安装，系统弹窗点「安装」。装完前别关玻璃签。"];
            });
        }];
    });
}
- (void)exportSigned {
    if (!self.signedPath) { [self status:@"先签名，签好才能导出"]; return; }
    UIActivityViewController *share = [[UIActivityViewController alloc]
        initWithActivityItems:@[[NSURL fileURLWithPath:self.signedPath]] applicationActivities:nil];
    share.popoverPresentationController.sourceView = self.view;
    [self presentViewController:share animated:YES completion:nil];
}
@end
