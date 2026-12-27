![](Resource/SDBridgeOC.png)
![language](https://img.shields.io/badge/Language-ObjectiveC-green)
![language](https://img.shields.io/badge/support-Javascript/Async/Await-green)
[![Support](https://img.shields.io/badge/support-iOS%2015%2B%20-FB7DEC.svg?style=flat)](https://www.apple.com/nl/ios/)&nbsp;

[SDBridgeSwift](https://github.com/SDBridge/SDBridgeSwift) is [here](https://github.com/SDBridge/SDBridgeSwift).

If your h5 partner confused about how to deal with iOS and Android.
[This Demo maybe help](https://github.com/SDBridge/TypeScriptDemo).

[视频接入教程和常见问题都在这里（遇到问题一定要看哦😯 ）](https://search.bilibili.com/all?keyword=SDBridgeOC&from_source=webtop_search&spm_id_from=333.788).

[YouTube video is here](https://www.youtube.com/channel/UCejg0KqpAvoEem4v5y1QbpA/videos).

### Manual installation
Drag the `SDBridgeOC` folder into your project.

In the dialog that appears, uncheck "Copy items into destination group's folder" and select "Create groups for any folders".

## Usage

Keep a strong reference to the bridge, and create it **before** loading the page.

```objc
#import <WebKit/WebKit.h>
#import "WebViewJavascriptBridge.h"

@interface WebViewController ()
@property (nonatomic, strong) WKWebView *webView;
@property (nonatomic, strong) WebViewJavascriptBridge *bridge;
@end

@implementation WebViewController

- (void)viewDidLoad {
    [super viewDidLoad];
    [self setupBridge];
    [self loadDemoPage];
}

- (void)setupBridge {
    self.webView = [[WKWebView alloc] initWithFrame:self.view.bounds
                                      configuration:[[WKWebViewConfiguration alloc] init]];
    [self.view addSubview:self.webView];

#if DEBUG
    BOOL hookConsole = YES;
#else
    BOOL hookConsole = NO;
#endif
    self.bridge = [WebViewJavascriptBridge bridgeForWebView:self.webView isHookConsole:hookConsole];

    // Native receives JS console.log / info / warn / error.
    // `level` is "log", "info", "warn" or "error".
    self.bridge.consolePipeBlock = ^(NSString *level, NSString *message) {
        NSLog(@"[%@] %@", level, message);
    };

    // JS calls this handler through bridge.callHandler(...)
    [self.bridge registerHandler:@"DeviceLoadJavascriptSuccess" handler:^(id data, WVJBResponseCallback responseCallback) {
        if (responseCallback) {
            responseCallback(@{@"result": @"iOS"});
        }
    }];
}

- (void)loadDemoPage {
    NSURL *fileURL = [[NSBundle mainBundle] URLForResource:@"Demo" withExtension:@"html"];
    if (!fileURL) {
        return;
    }
    [self.webView loadFileURL:fileURL allowingReadAccessToURL:[fileURL URLByDeletingLastPathComponent]];
}

@end
```

### Native calls JavaScript

`callHandler:data:responseCallback:` works for both sync and async JS handlers. The callback is invoked when JS calls `responseCallback`.

```objc
[self.bridge callHandler:@"GetToken" data:@{@"iOSKey": @"iOSValue"} responseCallback:^(id responseData) {
    if (!responseData) {
        NSLog(@"JS response is nil");
        return;
    }
    NSLog(@"%@", responseData);
}];

[self.bridge callHandler:@"AsyncCall" data:@{@"iOSKey": @"iOSValue"} responseCallback:^(id responseData) {
    NSLog(@"%@", responseData ?: @"JS response is nil");
}];
```

### JavaScript

The bridge script is injected automatically. Use `window.WebViewJavascriptBridge` after the page starts.

```javascript
const bridge = window.WebViewJavascriptBridge;

bridge.callHandler("DeviceLoadJavascriptSuccess", { key: "JSValue" }, function (response) {
    if (response.result === "iOS") {
        console.log("Javascript was loaded by iOS.");
    }
});

bridge.registerHandler("GetToken", function (data, responseCallback) {
    console.log(data);
    responseCallback({ token: "I am javascript's token" });
});

bridge.registerHandler("AsyncCall", function (data, responseCallback) {
    console.log(data);
    (async () => {
        const result = await Promise.resolve("Javascript async/await callback Ok");
        responseCallback({ token: result });
    })();
});
```

### Notes

- `isHookConsole` defaults to `YES`. Set it to `NO` if you do not need JS logs on native.
- `injectionTime` defaults to `WKUserScriptInjectionTimeAtDocumentStart`.
- Create the bridge before `loadRequest:` / `loadFileURL:allowingReadAccessToURL:`, otherwise the injected scripts will miss the current page.
- For local HTML, prefer `loadFileURL:allowingReadAccessToURL:` and grant access to the parent directory.
- Call `[bridge reset]` when you need to clear registered handlers and pending callbacks, for example before loading a new page that should start clean.

# History version update ?
[v1.0.5](https://github.com/SDBridge/SDBridgeOC)

1.OC can get console.log [Multi parameter](https://github.com/SDBridge/SDBridgeOC/blob/master/SDBridgeOC/SDJavascriptCode.m#L96).

## License

SDBridgeOC is released under the MIT license. [See LICENSE](https://github.com/SDBridge/SDBridgeOC/blob/master/LICENSE) for details.
