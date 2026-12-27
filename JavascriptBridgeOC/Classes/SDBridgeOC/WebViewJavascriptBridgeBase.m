//
//  WebViewJavascriptBridgeBase.m
//  TestPod
//
//  Created by 1 on 2020/4/29.
//  Copyright © 2020 1. All rights reserved.
//

#import "WebViewJavascriptBridgeBase.h"

@implementation WebViewJavascriptBridgeBase {
    long _uniqueId;
}

- (instancetype)init {
    if (self = [super init]) {
        self.messageHandlers = [NSMutableDictionary dictionary];
        self.responseCallbacks = [NSMutableDictionary dictionary];
        _uniqueId = 0;
    }
    return self;
}

- (void)reset {
    [self performOnMainSync:^{
        [self.responseCallbacks removeAllObjects];
        self->_uniqueId = 0;
    }];
}

- (void)registerHandler:(NSString *)handlerName handler:(WVJBHandler)handler {
    if (!handlerName || !handler) {
        return;
    }
    [self performOnMainSync:^{
        self.messageHandlers[handlerName] = [handler copy];
    }];
}

- (WVJBHandler)removeHandler:(NSString *)handlerName {
    if (!handlerName) {
        return nil;
    }
    __block WVJBHandler removed = nil;
    [self performOnMainSync:^{
        removed = self.messageHandlers[handlerName];
        [self.messageHandlers removeObjectForKey:handlerName];
    }];
    return removed;
}

- (void)sendData:(id)data responseCallback:(WVJBResponseCallback)responseCallback handlerName:(NSString *)handlerName {
    [self performOnMainSync:^{
        NSMutableDictionary *message = [NSMutableDictionary dictionary];
        if (data) {
            message[@"data"] = data;
        }
        NSString *callbackId = nil;
        if (responseCallback) {
            callbackId = [NSString stringWithFormat:@"objc_cb_%ld", ++self->_uniqueId];
            self.responseCallbacks[callbackId] = [responseCallback copy];
            message[@"callbackId"] = callbackId;
        }
        if (handlerName) {
            message[@"handlerName"] = handlerName;
        }
        if (![self dispatchMessage:message] && callbackId) {
            WVJBResponseCallback failedCallback = self.responseCallbacks[callbackId];
            [self.responseCallbacks removeObjectForKey:callbackId];
            if (failedCallback) {
                failedCallback(nil);
            }
        }
    }];
}

- (void)flushMessageQueue:(NSString *)messageQueueString {
    [self performOnMainSync:^{
        if (messageQueueString == nil || messageQueueString.length == 0) {
            NSLog(@"WebViewJavascriptBridge: WARNING: ObjC got nil while fetching the message queue JSON from webview. This can happen if the WebViewJavascriptBridge JS is not currently present in the webview, e.g if the webview just loaded a new page.");
            return;
        }
        WVJBMessage *message = [self deserializeMessageJSON:messageQueueString];
        if (![message isKindOfClass:[NSDictionary class]]) {
            NSLog(@"WebViewJavascriptBridge: WARNING: Invalid message received: %@", messageQueueString);
            return;
        }

        NSString *responseId = message[@"responseId"];
        if ([responseId isKindOfClass:[NSString class]]) {
            WVJBResponseCallback responseCallback = self.responseCallbacks[responseId];
            if (!responseCallback) {
                return;
            }
            responseCallback(message[@"responseData"]);
            [self.responseCallbacks removeObjectForKey:responseId];
            return;
        }

        WVJBResponseCallback responseCallback = nil;
        NSString *callbackId = message[@"callbackId"];
        if ([callbackId isKindOfClass:[NSString class]]) {
            __weak typeof(self) weakSelf = self;
            responseCallback = ^(id responseData) {
                if (responseData == nil) {
                    responseData = [NSNull null];
                }
                WVJBMessage *msg = @{ @"responseId": callbackId, @"responseData": responseData };
                [weakSelf dispatchMessage:msg];
            };
        }

        NSString *handlerName = message[@"handlerName"];
        if (![handlerName isKindOfClass:[NSString class]]) {
            return;
        }
        WVJBHandler handler = self.messageHandlers[handlerName];
        if (!handler) {
            NSLog(@"WVJBNoHandlerException, No handler for message from JS: %@", message);
            if (responseCallback) {
                responseCallback([NSNull null]);
            }
            return;
        }
        handler(message[@"data"], responseCallback);
    }];
}

- (NSString *)serializeMessage:(id)message pretty:(BOOL)pretty {
    NSError *error = nil;
    NSData *data = [NSJSONSerialization dataWithJSONObject:message
                                                   options:(NSJSONWritingOptions)(pretty ? NSJSONWritingPrettyPrinted : 0)
                                                     error:&error];
    if (!data) {
        NSLog(@"%@", error);
        return nil;
    }
    return [[NSString alloc] initWithData:data encoding:NSUTF8StringEncoding];
}

- (WVJBMessage *)deserializeMessageJSON:(NSString *)messageJSON {
    NSData *data = [messageJSON dataUsingEncoding:NSUTF8StringEncoding];
    if (!data) {
        return nil;
    }
    NSError *error = nil;
    id object = [NSJSONSerialization JSONObjectWithData:data options:NSJSONReadingAllowFragments error:&error];
    if (error) {
        NSLog(@"%@", error);
        return nil;
    }
    if (![object isKindOfClass:[NSDictionary class]]) {
        return nil;
    }
    return object;
}

- (NSString *)javaScriptStringLiteral:(NSString *)string {
    NSError *error = nil;
    NSData *data = [NSJSONSerialization dataWithJSONObject:@[string] options:0 error:&error];
    if (!data) {
        NSLog(@"%@", error);
        return nil;
    }
    NSString *encodedArray = [[NSString alloc] initWithData:data encoding:NSUTF8StringEncoding];
    if (encodedArray.length < 2) {
        return nil;
    }
    NSString *literal = [encodedArray substringWithRange:NSMakeRange(1, encodedArray.length - 2)];
    literal = [literal stringByReplacingOccurrencesOfString:@"\u2028" withString:@"\\u2028"];
    literal = [literal stringByReplacingOccurrencesOfString:@"\u2029" withString:@"\\u2029"];
    return literal;
}

- (BOOL)dispatchMessage:(WVJBMessage *)message {
    NSString *messageJSON = [self serializeMessage:message pretty:NO];
    NSString *messageLiteral = messageJSON ? [self javaScriptStringLiteral:messageJSON] : nil;
    if (!messageLiteral) {
        return NO;
    }

    NSString *javascriptCommand = [NSString stringWithFormat:@"WebViewJavascriptBridge.handleMessageFromNative(%@);", messageLiteral];
    NSString *callbackId = message[@"callbackId"];
    __weak typeof(self) weakSelf = self;
    void (^completionHandler)(id, NSError *) = ^(id result, NSError *error) {
        if (!error) {
            return;
        }
        NSLog(@"evaluateJavaScript failed: %@", error);
        if (![callbackId isKindOfClass:[NSString class]]) {
            return;
        }
        __strong typeof(weakSelf) strongSelf = weakSelf;
        WVJBResponseCallback failedCallback = strongSelf.responseCallbacks[callbackId];
        [strongSelf.responseCallbacks removeObjectForKey:callbackId];
        if (failedCallback) {
            failedCallback(nil);
        }
    };

    if ([[NSThread currentThread] isMainThread]) {
        [self.delegate evaluateJavascript:javascriptCommand completionHandler:completionHandler];
    } else {
        dispatch_async(dispatch_get_main_queue(), ^{
            [weakSelf.delegate evaluateJavascript:javascriptCommand completionHandler:completionHandler];
        });
    }
    return YES;
}

- (void)performOnMainSync:(dispatch_block_t)work {
    if ([NSThread isMainThread]) {
        work();
    } else {
        dispatch_sync(dispatch_get_main_queue(), work);
    }
}

@end
