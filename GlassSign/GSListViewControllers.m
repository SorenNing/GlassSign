// GSListViewControllers.m - IPA 库 / 证书管理 / 已签记录三页。
#import "GSViewControllers.h"
#import "GSStore.h"
#import "GSGlass.h"
#import "GSZip.h"
#import "GSInstall.h"
#import <UniformTypeIdentifiers/UniformTypeIdentifiers.h>

static UITableView *gsTable(id<UITableViewDataSource, UITableViewDelegate> vc, UIView *view) {
    [GSGlass applyBackgroundToView:view];
    UITableView *t = [[UITableView alloc] initWithFrame:view.bounds style:UITableViewStyleInsetGrouped];
    t.autoresizingMask = UIViewAutoresizingFlexibleWidth | UIViewAutoresizingFlexibleHeight;
    t.backgroundColor = UIColor.clearColor;
    t.dataSource = vc; t.delegate = vc;
    [view addSubview:t];
    return t;
}
static UITableViewCell *gsCell(UITableView *t, NSString *title, NSString *detail, UIImage *icon) {
    UITableViewCell *c = [t dequeueReusableCellWithIdentifier:@"c"];
    if (!c) c = [[UITableViewCell alloc] initWithStyle:UITableViewCellStyleSubtitle reuseIdentifier:@"c"];
    c.backgroundColor = [UIColor.whiteColor colorWithAlphaComponent:0.12];
    c.textLabel.text = title; c.textLabel.textColor = UIColor.whiteColor;
    c.detailTextLabel.text = detail;
    c.detailTextLabel.textColor = [UIColor.whiteColor colorWithAlphaComponent:0.75];
    c.detailTextLabel.numberOfLines = 0;
    c.imageView.image = icon;
    c.accessoryType = UITableViewCellAccessoryNone;
    return c;
}

// ---------------- IPA 库 ----------------
@interface GSLibraryViewController () <UITableViewDataSource, UITableViewDelegate, UIDocumentPickerDelegate>
@property (nonatomic) UITableView *table;
@property (nonatomic) NSArray<NSDictionary *> *items;
@end
@implementation GSLibraryViewController
- (void)viewDidLoad {
    [super viewDidLoad];
    self.title = @"IPA 库";
    self.table = gsTable(self, self.view);
    self.navigationItem.rightBarButtonItem =
        [[UIBarButtonItem alloc] initWithBarButtonSystemItem:UIBarButtonSystemItemAdd
            target:self action:@selector(importIPA)];
}
- (void)viewDidLayoutSubviews {
    [super viewDidLayoutSubviews];
    [GSGlass updateBackgroundInView:self.view];
}
- (void)viewWillAppear:(BOOL)animated {
    [super viewWillAppear:animated];
    self.items = GSStore.shared.library;
    [self.table reloadData];
}
- (void)importIPA {
    UTType *type = [UTType typeWithFilenameExtension:@"ipa"] ?: UTTypeData;
    UIDocumentPickerViewController *picker =
        [[UIDocumentPickerViewController alloc] initForOpeningContentTypes:@[type, UTTypeData] asCopy:YES];
    picker.delegate = self;
    picker.allowsMultipleSelection = YES;
    [self presentViewController:picker animated:YES completion:nil];
}
- (void)documentPicker:(UIDocumentPickerViewController *)controller didPickDocumentsAtURLs:(NSArray<NSURL *> *)urls {
    dispatch_async(dispatch_get_global_queue(QOS_CLASS_USER_INITIATED, 0), ^{
        NSMutableArray *items = [GSStore.shared.library mutableCopy];
        for (NSURL *url in urls) {
            NSString *dst = [[GSStore.shared dir:@"ipa"] stringByAppendingPathComponent:url.lastPathComponent];
            [NSFileManager.defaultManager removeItemAtPath:dst error:nil];
            if (![NSFileManager.defaultManager copyItemAtPath:url.path toPath:dst error:nil]) continue;
            NSString *work = [[GSStore.shared dir:@"work"] stringByAppendingPathComponent:[GSStore newId]];
            NSDictionary *info = nil; NSString *iconFile = @"";
            if ([GSZip extractZipAtPath:dst toDirectory:work error:nil]) {
                NSString *payload = [work stringByAppendingPathComponent:@"Payload"];
                for (NSString *f in [NSFileManager.defaultManager contentsOfDirectoryAtPath:payload error:nil]) {
                    if (![f hasSuffix:@".app"]) continue;
                    NSString *app = [payload stringByAppendingPathComponent:f];
                    info = [NSDictionary dictionaryWithContentsOfFile:[app stringByAppendingPathComponent:@"Info.plist"]];
                    for (NSString *img in [NSFileManager.defaultManager contentsOfDirectoryAtPath:app error:nil]) {
                        if ([img hasPrefix:@"AppIcon"] && [img hasSuffix:@".png"]) {
                            iconFile = [NSString stringWithFormat:@"%@.png", [GSStore newId]];
                            [NSFileManager.defaultManager copyItemAtPath:[app stringByAppendingPathComponent:img]
                                toPath:[[GSStore.shared dir:@"icons"] stringByAppendingPathComponent:iconFile] error:nil];
                            break;
                        }
                    }
                    break;
                }
                [NSFileManager.defaultManager removeItemAtPath:work error:nil];
            }
            [items insertObject:@{
                @"id": [GSStore newId], @"file": url.lastPathComponent,
                @"name": info[@"CFBundleDisplayName"] ?: info[@"CFBundleName"] ?: url.lastPathComponent,
                @"bundleId": info[@"CFBundleIdentifier"] ?: @"",
                @"version": info[@"CFBundleShortVersionString"] ?: info[@"CFBundleVersion"] ?: @"",
                @"icon": iconFile,
                @"added": [[NSISO8601DateFormatter new] stringFromDate:[NSDate date]] ?: @"",
            } atIndex:0];
        }
        [GSStore.shared saveLibrary:items];
        dispatch_async(dispatch_get_main_queue(), ^{
            self.items = GSStore.shared.library;
            [self.table reloadData];
        });
    });
}
- (NSInteger)tableView:(UITableView *)t numberOfRowsInSection:(NSInteger)s { return self.items.count; }
- (UITableViewCell *)tableView:(UITableView *)t cellForRowAtIndexPath:(NSIndexPath *)ip {
    NSDictionary *it = self.items[ip.row];
    UIImage *icon = [it[@"icon"] length]
        ? [UIImage imageWithContentsOfFile:[[GSStore.shared dir:@"icons"] stringByAppendingPathComponent:it[@"icon"]]]
        : nil;
    UITableViewCell *c = gsCell(t, it[@"name"],
        [NSString stringWithFormat:@"%@ · 版本 %@\n点一下去签名", it[@"bundleId"], it[@"version"]], icon);
    c.accessoryType = UITableViewCellAccessoryDisclosureIndicator;
    return c;
}
- (void)tableView:(UITableView *)t didSelectRowAtIndexPath:(NSIndexPath *)ip {
    [t deselectRowAtIndexPath:ip animated:YES];
    [self.signVC useLibraryItem:self.items[ip.row]];
    self.tabBarController.selectedIndex = 0;
}
- (BOOL)tableView:(UITableView *)t canEditRowAtIndexPath:(NSIndexPath *)ip { return YES; }
- (void)tableView:(UITableView *)t commitEditingStyle:(UITableViewCellEditingStyle)style forRowAtIndexPath:(NSIndexPath *)ip {
    if (style != UITableViewCellEditingStyleDelete) return;
    NSDictionary *it = self.items[ip.row];
    [NSFileManager.defaultManager removeItemAtPath:
        [[GSStore.shared dir:@"ipa"] stringByAppendingPathComponent:it[@"file"]] error:nil];
    NSMutableArray *items = [self.items mutableCopy];
    [items removeObjectAtIndex:ip.row];
    [GSStore.shared saveLibrary:items];
    self.items = items;
    [t deleteRowsAtIndexPaths:@[ip] withRowAnimation:UITableViewRowAnimationAutomatic];
}
@end

// ---------------- 证书管理 ----------------
@interface GSCertsViewController () <UITableViewDataSource, UITableViewDelegate, UIDocumentPickerDelegate>
@property (nonatomic) UITableView *table;
@property (nonatomic) NSArray<NSDictionary *> *certs;
@property (nonatomic) NSString *pendingP12;   // 等描述文件的半套证书
@end
@implementation GSCertsViewController
- (void)viewDidLoad {
    [super viewDidLoad];
    self.title = @"证书";
    self.table = gsTable(self, self.view);
    self.navigationItem.rightBarButtonItem =
        [[UIBarButtonItem alloc] initWithBarButtonSystemItem:UIBarButtonSystemItemAdd
            target:self action:@selector(addCert)];
}
- (void)viewDidLayoutSubviews {
    [super viewDidLayoutSubviews];
    [GSGlass updateBackgroundInView:self.view];
}
- (void)viewWillAppear:(BOOL)animated {
    [super viewWillAppear:animated];
    self.certs = GSStore.shared.certs;
    [self.table reloadData];
}
- (void)addCert {
    UIAlertController *a = [UIAlertController alertControllerWithTitle:@"导入证书"
        message:@"先选 .p12，再选 .mobileprovision 描述文件，两样凑齐一套。密码签名时现输，不保存。"
        preferredStyle:UIAlertControllerStyleAlert];
    [a addAction:[UIAlertAction actionWithTitle:@"选 .p12 证书" style:UIAlertActionStyleDefault
        handler:^(UIAlertAction *_) { [self pickExt:@"p12"]; }]];
    [a addAction:[UIAlertAction actionWithTitle:@"取消" style:UIAlertActionStyleCancel handler:nil]];
    [self presentViewController:a animated:YES completion:nil];
}
- (void)pickExt:(NSString *)ext {
    UTType *type = [UTType typeWithFilenameExtension:ext] ?: UTTypeData;
    UIDocumentPickerViewController *picker =
        [[UIDocumentPickerViewController alloc] initForOpeningContentTypes:@[type, UTTypeData] asCopy:YES];
    picker.delegate = self;
    [self presentViewController:picker animated:YES completion:nil];
}
- (void)documentPicker:(UIDocumentPickerViewController *)controller didPickDocumentsAtURLs:(NSArray<NSURL *> *)urls {
    NSURL *url = urls.firstObject; if (!url) return;
    if ([url.pathExtension.lowercaseString isEqual:@"p12"]) {
        NSString *dst = [[GSStore.shared dir:@"work"] stringByAppendingPathComponent:url.lastPathComponent];
        [NSFileManager.defaultManager removeItemAtPath:dst error:nil];
        [NSFileManager.defaultManager copyItemAtPath:url.path toPath:dst error:nil];
        self.pendingP12 = dst;
        [self pickExt:@"mobileprovision"];
        return;
    }
    if (!self.pendingP12) return;
    NSString *certId = [GSStore newId];
    NSString *dir = [GSStore.shared certDir:certId];
    NSString *p12Name = self.pendingP12.lastPathComponent;
    NSString *provName = url.lastPathComponent;
    [NSFileManager.defaultManager copyItemAtPath:self.pendingP12
        toPath:[dir stringByAppendingPathComponent:p12Name] error:nil];
    [NSFileManager.defaultManager copyItemAtPath:url.path
        toPath:[dir stringByAppendingPathComponent:provName] error:nil];
    NSDictionary *prov = [GSStore parseProvisionAtPath:[dir stringByAppendingPathComponent:provName]];
    NSString *name = prov[@"team"] ?: [p12Name stringByDeletingPathExtension];
    NSMutableArray *certs = [GSStore.shared.certs mutableCopy];
    [certs addObject:@{
        @"id": certId, @"name": name, @"p12": p12Name, @"prov": provName,
        @"appId": prov[@"appId"] ?: @"", @"team": prov[@"team"] ?: @"",
        @"expires": prov[@"expires"] ?: @"",
    }];
    [GSStore.shared saveCerts:certs];
    [GSStore.shared setCurrentCertId:certId];
    self.pendingP12 = nil;
    self.certs = GSStore.shared.certs;
    [self.table reloadData];
}
- (NSInteger)tableView:(UITableView *)t numberOfRowsInSection:(NSInteger)s { return self.certs.count; }
- (UITableViewCell *)tableView:(UITableView *)t cellForRowAtIndexPath:(NSIndexPath *)ip {
    NSDictionary *c = self.certs[ip.row];
    BOOL current = [c[@"id"] isEqual:GSStore.shared.currentCert[@"id"]];
    NSString *expText = @"到期时间未知";
    NSDate *exp = [c[@"expires"] length] ? [[NSISO8601DateFormatter new] dateFromString:c[@"expires"]] : nil;
    if (exp) {
        NSInteger days = (NSInteger)([exp timeIntervalSinceNow] / 86400);
        NSDateFormatter *fmt = [NSDateFormatter new];
        fmt.dateFormat = @"yyyy-MM-dd";
        expText = days < 0
            ? [NSString stringWithFormat:@"已于 %@ 过期！签的应用会打不开", [fmt stringFromDate:exp]]
            : [NSString stringWithFormat:@"%@ 到期（还剩 %ld 天）%@", [fmt stringFromDate:exp], (long)days,
               days <= 30 ? @"，快续期" : @""];
    }
    UITableViewCell *cell = gsCell(t,
        [NSString stringWithFormat:@"%@%@", c[@"name"], current ? @"（当前使用）" : @""],
        [NSString stringWithFormat:@"%@\n%@", c[@"appId"], expText], nil);
    cell.accessoryType = current ? UITableViewCellAccessoryCheckmark : UITableViewCellAccessoryNone;
    return cell;
}
- (void)tableView:(UITableView *)t didSelectRowAtIndexPath:(NSIndexPath *)ip {
    [t deselectRowAtIndexPath:ip animated:YES];
    [GSStore.shared setCurrentCertId:self.certs[ip.row][@"id"]];
    [t reloadData];
}
- (BOOL)tableView:(UITableView *)t canEditRowAtIndexPath:(NSIndexPath *)ip { return YES; }
- (void)tableView:(UITableView *)t commitEditingStyle:(UITableViewCellEditingStyle)style forRowAtIndexPath:(NSIndexPath *)ip {
    if (style != UITableViewCellEditingStyleDelete) return;
    [NSFileManager.defaultManager removeItemAtPath:[GSStore.shared certDir:self.certs[ip.row][@"id"]] error:nil];
    NSMutableArray *certs = [self.certs mutableCopy];
    [certs removeObjectAtIndex:ip.row];
    [GSStore.shared saveCerts:certs];
    self.certs = certs;
    [t deleteRowsAtIndexPaths:@[ip] withRowAnimation:UITableViewRowAnimationAutomatic];
}
@end

// ---------------- 已签记录 ----------------
@interface GSRecordsViewController () <UITableViewDataSource, UITableViewDelegate>
@property (nonatomic) UITableView *table;
@property (nonatomic) NSArray<NSDictionary *> *records;
@end
@implementation GSRecordsViewController
- (void)viewDidLoad {
    [super viewDidLoad];
    self.title = @"已签记录";
    self.table = gsTable(self, self.view);
}
- (void)viewDidLayoutSubviews {
    [super viewDidLayoutSubviews];
    [GSGlass updateBackgroundInView:self.view];
}
- (void)viewWillAppear:(BOOL)animated {
    [super viewWillAppear:animated];
    self.records = GSStore.shared.records;
    [self.table reloadData];
}
- (NSInteger)tableView:(UITableView *)t numberOfRowsInSection:(NSInteger)s { return self.records.count; }
- (UITableViewCell *)tableView:(UITableView *)t cellForRowAtIndexPath:(NSIndexPath *)ip {
    NSDictionary *r = self.records[ip.row];
    NSDate *d = [r[@"date"] length] ? [[NSISO8601DateFormatter new] dateFromString:r[@"date"]] : nil;
    NSDateFormatter *fmt = [NSDateFormatter new];
    fmt.dateFormat = @"MM-dd HH:mm";
    return gsCell(t, r[@"name"],
        [NSString stringWithFormat:@"%@ · 版本 %@ · 证书 %@\n%@ · 点一下安装/导出",
            r[@"bundleId"], r[@"version"], r[@"certName"],
            d ? [fmt stringFromDate:d] : @""], nil);
}
- (void)tableView:(UITableView *)t didSelectRowAtIndexPath:(NSIndexPath *)ip {
    [t deselectRowAtIndexPath:ip animated:YES];
    NSDictionary *r = self.records[ip.row];
    NSString *path = [[GSStore.shared dir:@"signed"] stringByAppendingPathComponent:r[@"file"]];
    UIAlertController *a = [UIAlertController alertControllerWithTitle:r[@"name"]
        message:r[@"file"] preferredStyle:UIAlertControllerStyleActionSheet];
    [a addAction:[UIAlertAction actionWithTitle:@"安装到手机" style:UIAlertActionStyleDefault
        handler:^(UIAlertAction *_) {
            [GSInstall installIPAAtPath:path name:r[@"name"] bundleId:r[@"bundleId"]
                                version:r[@"version"] fromViewController:self];
        }]];
    [a addAction:[UIAlertAction actionWithTitle:@"导出 / 分享" style:UIAlertActionStyleDefault
        handler:^(UIAlertAction *_) {
            UIActivityViewController *share = [[UIActivityViewController alloc]
                initWithActivityItems:@[[NSURL fileURLWithPath:path]] applicationActivities:nil];
            share.popoverPresentationController.sourceView = self.view;
            [self presentViewController:share animated:YES completion:nil];
        }]];
    [a addAction:[UIAlertAction actionWithTitle:@"取消" style:UIAlertActionStyleCancel handler:nil]];
    a.popoverPresentationController.sourceView = self.view;
    [self presentViewController:a animated:YES completion:nil];
}
- (BOOL)tableView:(UITableView *)t canEditRowAtIndexPath:(NSIndexPath *)ip { return YES; }
- (void)tableView:(UITableView *)t commitEditingStyle:(UITableViewCellEditingStyle)style forRowAtIndexPath:(NSIndexPath *)ip {
    if (style != UITableViewCellEditingStyleDelete) return;
    [NSFileManager.defaultManager removeItemAtPath:
        [[GSStore.shared dir:@"signed"] stringByAppendingPathComponent:self.records[ip.row][@"file"]] error:nil];
    NSMutableArray *records = [self.records mutableCopy];
    [records removeObjectAtIndex:ip.row];
    [GSStore.shared saveRecords:records];
    self.records = records;
    [t deleteRowsAtIndexPaths:@[ip] withRowAnimation:UITableViewRowAnimationAutomatic];
}
@end
