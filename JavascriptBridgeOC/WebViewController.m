//
//  WebViewController.m
//  JavascriptBridgeOC
//
//  Created by 1 on 2022/3/22.
//

#import "WebViewController.h"
#import "WebViewJavascriptBridge.h"

@interface WebViewController () <WKNavigationDelegate>
@property (nonatomic, strong) WKWebView *webView;
@property (nonatomic, strong) WebViewJavascriptBridge *bridge;
@property (nonatomic, strong) UIButton *callSyncBtn;
@property (nonatomic, strong) UIButton *callAsyncBtn;
@end

@implementation WebViewController

- (void)viewDidLoad {
    [super viewDidLoad];
    [self setupView];
    [self setupNav];
}

- (void)setupView {
    self.view.backgroundColor = [UIColor whiteColor];
    WKWebViewConfiguration *webViewConfiguration = [[WKWebViewConfiguration alloc] init];
    CGRect frame = CGRectMake(0, 100, CGRectGetWidth(self.view.bounds), CGRectGetHeight(self.view.bounds) - 100);
    self.webView = [[WKWebView alloc] initWithFrame:frame configuration:webViewConfiguration];
    self.webView.navigationDelegate = self;
    [self.view addSubview:self.webView];

#if DEBUG
    BOOL hookConsole = YES;
#else
    BOOL hookConsole = NO;
#endif
    self.bridge = [WebViewJavascriptBridge bridgeForWebView:self.webView isHookConsole:hookConsole];
    self.bridge.consolePipeBlock = ^(NSString *level, NSString *message) {
        NSLog(@"[%@] %@", level, message);
    };
    [self.bridge registerHandler:@"DeviceLoadJavascriptSuccess" handler:^(id data, WVJBResponseCallback responseCallback) {
        if (responseCallback) {
            responseCallback(@{@"result": @"iOS"});
        }
    }];

    NSURL *fileURL = [[NSBundle mainBundle] URLForResource:@"Demo" withExtension:@"html"];
    if (!fileURL) {
        NSLog(@"Demo.html not found");
        return;
    }
    [self.webView loadFileURL:fileURL allowingReadAccessToURL:[fileURL URLByDeletingLastPathComponent]];
    [self.view addSubview:self.callSyncBtn];
    [self.view addSubview:self.callAsyncBtn];
}

- (void)setupNav {
    self.title = @"WebViewController";
}

- (void)callSyncFunction {
    NSDictionary *data = @{@"iOSKey00": @"iOSValue00"};
    __weak typeof(self) weakSelf = self;
    [self.bridge callHandler:@"GetToken" data:data responseCallback:^(id responseData) {
        [weakSelf printJSResponse:responseData];
    }];
}

- (void)callAsyncFunction {
    NSDictionary *data = @{@"iOSKey01": @"iOSValue01"};
    __weak typeof(self) weakSelf = self;
    [self.bridge callHandler:@"AsyncCall" data:data responseCallback:^(id responseData) {
        [weakSelf printJSResponse:responseData];
    }];
}

- (void)printJSResponse:(id)responseData {
    if (!responseData) {
        NSLog(@"JS response is nil");
        return;
    }
    NSLog(@"%@", responseData);
}

- (UIButton *)callSyncBtn {
    if (!_callSyncBtn) {
        _callSyncBtn = [UIButton buttonWithType:UIButtonTypeCustom];
        _callSyncBtn.frame = CGRectMake(40, [UIScreen mainScreen].bounds.size.height - 100, 150, 40);
        [_callSyncBtn setTitle:@"callSyncBtn" forState:UIControlStateNormal];
        _callSyncBtn.layer.masksToBounds = YES;
        _callSyncBtn.layer.cornerRadius = 6;
        _callSyncBtn.backgroundColor = [UIColor brownColor];
        [_callSyncBtn addTarget:self action:@selector(callSyncFunction) forControlEvents:UIControlEventTouchUpInside];
    }
    return _callSyncBtn;
}

- (UIButton *)callAsyncBtn {
    if (!_callAsyncBtn) {
        _callAsyncBtn = [UIButton buttonWithType:UIButtonTypeCustom];
        _callAsyncBtn.frame = CGRectMake([UIScreen mainScreen].bounds.size.width - 200, [UIScreen mainScreen].bounds.size.height - 100, 150, 40);
        [_callAsyncBtn setTitle:@"callAsyncBtn" forState:UIControlStateNormal];
        _callAsyncBtn.layer.masksToBounds = YES;
        _callAsyncBtn.layer.cornerRadius = 6;
        _callAsyncBtn.backgroundColor = [UIColor brownColor];
        [_callAsyncBtn addTarget:self action:@selector(callAsyncFunction) forControlEvents:UIControlEventTouchUpInside];
    }
    return _callAsyncBtn;
}

- (void)webView:(WKWebView *)webView didStartProvisionalNavigation:(WKNavigation *)navigation {
    NSLog(@"%@", NSStringFromSelector(_cmd));
}

- (void)webView:(WKWebView *)webView didFinishNavigation:(WKNavigation *)navigation {
    NSLog(@"%@", NSStringFromSelector(_cmd));
}

- (void)webView:(WKWebView *)webView didFailNavigation:(WKNavigation *)navigation withError:(NSError *)error {
    NSLog(@"didFail----> %@", error);
}

- (void)dealloc {
    NSLog(@"WebViewController dealloc");
}
@end
