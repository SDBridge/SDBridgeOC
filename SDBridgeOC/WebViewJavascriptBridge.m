//
//  WebViewJavascriptBridge.m
//  TestPod
//
//  Created by 1 on 2020/4/29.
//  Copyright © 2020 1. All rights reserved.
//

#import "WebViewJavascriptBridge.h"
#import "WebViewJavascriptLeakAvoider.h"
#import "SDJavascriptCode.h"

static NSString * const PipeTypeNormal = @"normal";
static NSString * const PipeTypeConsole = @"console";

@interface WebViewJavascriptBridge ()
@property (strong, nonatomic) WebViewJavascriptBridgeBase *base;
@property (weak, nonatomic) WKWebView *webView;
@property (assign, nonatomic) BOOL isHookConsole;
@property (assign, nonatomic) WKUserScriptInjectionTime injectionTime;
@end

@implementation WebViewJavascriptBridge

+ (instancetype)bridgeForWebView:(WKWebView *)webView {
    return [self bridgeForWebView:webView isHookConsole:YES injectionTime:WKUserScriptInjectionTimeAtDocumentStart];
}

+ (instancetype)bridgeForWebView:(WKWebView *)webView
                   isHookConsole:(BOOL)isHookConsole {
    return [self bridgeForWebView:webView isHookConsole:isHookConsole injectionTime:WKUserScriptInjectionTimeAtDocumentStart];
}

+ (instancetype)bridgeForWebView:(WKWebView *)webView
                   isHookConsole:(BOOL)isHookConsole
                   injectionTime:(WKUserScriptInjectionTime)injectionTime {
    WebViewJavascriptBridge *bridge = [[self alloc] init];
    bridge.webView = webView;
    bridge.isHookConsole = isHookConsole;
    bridge.injectionTime = injectionTime;
    [bridge setupInstance];
    return bridge;
}

- (void)reset {
    [self.base reset];
}

- (void)callHandler:(NSString *)handlerName {
    [self callHandler:handlerName data:nil responseCallback:nil];
}

- (void)callHandler:(NSString *)handlerName data:(id)data {
    [self callHandler:handlerName data:data responseCallback:nil];
}

- (void)callHandler:(NSString *)handlerName data:(id)data responseCallback:(WVJBResponseCallback)responseCallback {
    [self.base sendData:data responseCallback:responseCallback handlerName:handlerName];
}

- (void)registerHandler:(NSString *)handlerName handler:(WVJBHandler)handler {
    if (!handlerName || !handler) {
        return;
    }
    [self.base registerHandler:handlerName handler:handler];
}

- (void)removeHandler:(NSString *)handlerName {
    [self.base removeHandler:handlerName];
}

- (void)setupInstance {
    self.base = [[WebViewJavascriptBridgeBase alloc] init];
    self.base.delegate = self;
    [self addScriptMessageHandler];
    [self injectJavascriptFile];
}

- (void)userContentController:(WKUserContentController *)userContentController didReceiveScriptMessage:(WKScriptMessage *)message {
    NSString *name = message.name;
    if ([name isEqualToString:PipeTypeConsole]) {
        if (![message.body isKindOfClass:[NSDictionary class]]) {
            return;
        }
        NSDictionary *payload = (NSDictionary *)message.body;
        NSString *level = payload[@"level"];
        NSString *logMessage = payload[@"message"];
        if (![level isKindOfClass:[NSString class]] || ![logMessage isKindOfClass:[NSString class]]) {
            return;
        }
        if (self.consolePipeBlock) {
            self.consolePipeBlock(level, logMessage);
        }
    } else if ([name isEqualToString:PipeTypeNormal]) {
        if (![message.body isKindOfClass:[NSString class]]) {
            return;
        }
        [self.base flushMessageQueue:(NSString *)message.body];
    }
}

- (void)injectJavascriptFile {
    [self injectJavascriptCode:[SDJavascriptCode bridge] forMainFrameOnly:YES];
    if (self.isHookConsole) {
        [self injectJavascriptCode:[SDJavascriptCode hookConsole] forMainFrameOnly:NO];
    }
}

- (void)injectJavascriptCode:(NSString *)javascriptCode forMainFrameOnly:(BOOL)forMainFrameOnly {
    if (javascriptCode.length == 0) {
        return;
    }
    WKUserScript *userScript = [[WKUserScript alloc] initWithSource:javascriptCode
                                                      injectionTime:self.injectionTime
                                                   forMainFrameOnly:forMainFrameOnly];
    [self.webView.configuration.userContentController addUserScript:userScript];
}

- (void)addScriptMessageHandler {
    WebViewJavascriptLeakAvoider *leakAvoider = [[WebViewJavascriptLeakAvoider alloc] initWithDelegate:self];
    [self.webView.configuration.userContentController addScriptMessageHandler:leakAvoider name:PipeTypeNormal];
    if (self.isHookConsole) {
        [self.webView.configuration.userContentController addScriptMessageHandler:leakAvoider name:PipeTypeConsole];
    }
}

- (void)removeScriptMessageHandler {
    [self.webView.configuration.userContentController removeScriptMessageHandlerForName:PipeTypeNormal];
    if (self.isHookConsole) {
        [self.webView.configuration.userContentController removeScriptMessageHandlerForName:PipeTypeConsole];
    }
}

- (void)evaluateJavascript:(NSString *)javascriptCommand
         completionHandler:(void (^)(id _Nullable, NSError * _Nullable))completionHandler {
    if (!self.webView) {
        if (completionHandler) {
            NSError *error = [NSError errorWithDomain:@"WebViewJavascriptBridge"
                                                 code:-1
                                             userInfo:@{NSLocalizedDescriptionKey: @"WKWebView is nil"}];
            completionHandler(nil, error);
        }
        return;
    }
    [self.webView evaluateJavaScript:javascriptCommand completionHandler:completionHandler];
}

- (void)dealloc {
    NSLog(@"WebViewJavascriptBridge dealloc");
    [self removeScriptMessageHandler];
}
@end
