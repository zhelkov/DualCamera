#import <Foundation/Foundation.h>

NS_ASSUME_NONNULL_BEGIN

/// Выполняет блок и перехватывает исключения Objective-C.
///
/// AVFoundation (например, `setWhiteBalanceModeLocked` или
/// `setExposureModeCustom`) при недопустимых значениях генерирует
/// `NSInvalidArgumentException`. Swift такое исключение поймать не может —
/// процесс завершается. Возвращаемое значение: `nil`, если исключения не было,
/// иначе строка «Имя: причина».
FOUNDATION_EXPORT NSString * _Nullable DCPerformCatchingException(void (^block)(void));

NS_ASSUME_NONNULL_END
