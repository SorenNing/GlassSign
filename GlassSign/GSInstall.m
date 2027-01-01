#import "GSInstall.h"
#import "GSStore.h"
#import <WebKit/WebKit.h>
#import <Network/Network.h>

static nw_listener_t gsListener;
static NSString *gsServingPath;
static UIBackgroundTaskIdentifier gsBgTask;

@implementation GSInstall
+ (void)installIPAAtPath:(NSString *)ipaPath name:(NSString *)name
                bundleId:(NSString *)bundleId version:(NSString *)version
      fromViewController:(UIViewController *)vc {
    gsServingPath = ipaPath;
    [self startServer];
    NSString *fetch = @"http://127.0.0.1:8765/app.ipa";
    NSURLComponents *gen = [NSURLComponents componentsWithString:@"https://api.palera.in/genPlist"];
    gen.queryItems = @[
        [NSURLQueryItem queryItemWithName:@"bundleid" value:bundleId ?: @""],
        [NSURLQueryItem queryItemWithName:@"name" value:name ?: @"应用"],
        [NSURLQueryItem queryItemWithName:@"version" value:version ?: @"1.0"],
        [NSURLQueryItem queryItemWithName:@"fetchurl" value:fetch],
    ];
    NSString *plist = gen.URL.absoluteString;
    NSString *itms = [NSString stringWithFormat:@"itms-services://?action=download-manifest&url=%@",
        [plist stringByAddingPercentEncodingWithAllowedCharacters:
            [NSCharacterSet characterSetWithCharactersInString:@"ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789-._~"]]];
    NSString *html = [NSString stringWithFormat:
        @"<html><body><script>location.href='%@';</script>正在唤起安装…如果没反应，回到玻璃签再点一次「安装」。</body></html>", itms];
    NSString *htmlPath = [[GSStore.shared dir:nil] stringByAppendingPathComponent:@"install.html"];
    [html writeToFile:htmlPath atomically:YES encoding:NSUTF8StringEncoding error:nil];
    WKWebView *web = [[WKWebView alloc] initWithFrame:vc.view.bounds];
    UIViewController *host = [UIViewController new];
    host.view = web; host.title = @"安装";
    host.navigationItem.rightBarButtonItem =
        [[UIBarButtonItem alloc] initWithBarButtonSystemItem:UIBarButtonSystemItemDone
            target:self action:@selector(closeInstall:)];
    [web loadRequest:[NSURLRequest requestWithURL:[NSURL URLWithString:@"http://127.0.0.1:8765/install.html"]]];
    [vc presentViewController:[[UINavigationController alloc] initWithRootViewController:host]
                     animated:YES completion:nil];
}
+ (void)closeInstall:(id)sender {
    UIViewController *vc = nil;
    for (UIWindowScene *scene in UIApplication.sharedApplication.connectedScenes)
        for (UIWindow *w in scene.windows) if (w.isKeyWindow) vc = w.rootViewController;
    [vc dismissViewControllerAnimated:YES completion:nil];
}
+ (void)startServer {
    if (gsListener) return;
    gsBgTask = [UIApplication.sharedApplication beginBackgroundTaskWithExpirationHandler:^{}];
    nw_parameters_t params = nw_parameters_create_secure_tcp(NW_PARAMETERS_DISABLE_PROTOCOL, NW_PARAMETERS_DEFAULT_CONFIGURATION);
    gsListener = nw_listener_create_with_port("8765", params);
    nw_listener_set_new_connection_handler(gsListener, ^(nw_connection_t conn) {
        nw_connection_set_queue(conn, dispatch_get_global_queue(QOS_CLASS_USER_INITIATED, 0));
        nw_connection_start(conn);
        nw_connection_receive(conn, 1, 65536, ^(dispatch_data_t content, nw_content_context_t ctx, bool done, nw_error_t error) {
            NSString *req = content ? [[NSString alloc] initWithData:(NSData *)content encoding:NSUTF8StringEncoding] : @"";
            NSString *path = [req containsString:@"/install.html"]
                ? [[GSStore.shared dir:nil] stringByAppendingPathComponent:@"install.html"]
                : gsServingPath;
            NSData *body = path ? [NSData dataWithContentsOfFile:path] : nil;
            NSString *type = [path hasSuffix:@".html"] ? @"text/html" : @"application/octet-stream";
            NSString *head = [NSString stringWithFormat:
                @"HTTP/1.1 %@\r\nContent-Type: %@\r\nContent-Length: %lu\r\nConnection: close\r\n\r\n",
                body ? @"200 OK" : @"404 Not Found", type, (unsigned long)body.length];
            NSMutableData *resp = [[head dataUsingEncoding:NSUTF8StringEncoding] mutableCopy];
            if (body) [resp appendData:body];
            nw_connection_send(conn, (dispatch_data_t)resp, NW_CONNECTION_DEFAULT_MESSAGE_CONTEXT, true,
                               ^(nw_error_t e) { nw_connection_cancel(conn); });
        });
    });
    nw_listener_set_queue(gsListener, dispatch_get_global_queue(QOS_CLASS_USER_INITIATED, 0));
    nw_listener_start(gsListener);
}
@end
