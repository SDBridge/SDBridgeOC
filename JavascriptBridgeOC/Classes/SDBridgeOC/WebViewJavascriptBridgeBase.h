//
//  WebViewJavascriptBridgeBase.h
//  TestPod
//
//  Created by 1 on 2020/4/29.
//  Copyright © 2020 1. All rights reserved.
//

#import <Foundation/Foundation.h>

NS_ASSUME_NONNULL_BEGIN
@protocol WebViewJavascriptBridgeBaseDelegate <NSObject>
- (void)evaluateJavascript:(NSString *)javascriptCommand
         completionHandler:(void (^ _Nullable)(id _Nullable result, NSError * _Nullable error))completionHandler;
@end
typedef NSDictionary WVJBMessage;
typedef void (^WVJBResponseCallback)(id _Nullable responseData);
typedef void (^WVJBHandler)(id _Nullable data, WVJBResponseCallback _Nullable responseCallback);

@interface WebViewJavascriptBridgeBase : NSObject
@property (weak, nonatomic) id <WebViewJavascriptBridgeBaseDelegate> delegate;
@property (strong, nonatomic) NSMutableDictionary *responseCallbacks;
@property (strong, nonatomic) NSMutableDictionary *messageHandlers;

- (void)reset;
- (void)registerHandler:(NSString *)handlerName handler:(WVJBHandler)handler;
- (nullable WVJBHandler)removeHandler:(NSString *)handlerName;
- (void)sendData:(id)data responseCallback:(WVJBResponseCallback)responseCallback handlerName:(NSString *)handlerName;
- (void)flushMessageQueue:(NSString *)messageQueueString;
@end

NS_ASSUME_NONNULL_END
