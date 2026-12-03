#import "ExceptionCatcher.h"

NSString * _Nullable DCPerformCatchingException(void (^block)(void)) {
    @try {
        block();
        return nil;
    }
    @catch (NSException *exception) {
        NSString *reason = exception.reason ?: @"без описания";
        return [NSString stringWithFormat:@"%@: %@", exception.name, reason];
    }
}
