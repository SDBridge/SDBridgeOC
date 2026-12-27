//
//  WebViewJavascriptBridge.h
//  TestPod
//
//  Created by 1 on 2020/4/29.
//  Copyright © 2020 1. All rights reserved.
//

#import <Foundation/Foundation.h>
#import "WebViewJavascriptBridgeBase.h"
#import <WebKit/WebKit.h>
NS_ASSUME_NONNULL_BEGIN
typedef void (^ConsolePipeBlock)(NSString *level, NSString *message);
@interface WebViewJavascriptBridge : NSObject<WebViewJavascriptBridgeBaseDelegate, WKScriptMessageHandler>
@property (nullable, copy, nonatomic) ConsolePipeBlock consolePipeBlock;
+ (instancetype)bridgeForWebView:(WKWebView *)webView;
+ (instancetype)bridgeForWebView:(WKWebView *)webView
                   isHookConsole:(BOOL)isHookConsole;
+ (instancetype)bridgeForWebView:(WKWebView *)webView
                   isHookConsole:(BOOL)isHookConsole
                   injectionTime:(WKUserScriptInjectionTime)injectionTime;
- (void)reset;
- (void)registerHandler:(NSString *)handlerName handler:(nullable WVJBHandler)handler;
- (void)removeHandler:(NSString *)handlerName;
- (void)callHandler:(NSString *)handlerName;
- (void)callHandler:(NSString *)handlerName data:(nullable id)data;
- (void)callHandler:(NSString *)handlerName data:(nullable id)data responseCallback:(nullable WVJBResponseCallback)responseCallback;
@end

NS_ASSUME_NONNULL_END
