//
//  ControlFileParserFast.h
//  Sileo
//
//  Created by CoolStar on 9/2/19.
//  Copyright © 2022 Sileo Team. All rights reserved.
//

#include <CoreFoundation/CoreFoundation.h>
// 新版 SDK / clang 不再间接引入 stdint.h / stdbool.h，必须显式包含
#include <stdint.h>
#include <stdbool.h>

#ifndef ControlFileParserFast_h
#define ControlFileParserFast_h

void parseControlFile(const uint8_t *_Nonnull, size_t, bool, void (^__nonnull callback)(const char *_Nonnull key, const char *_Nonnull value), void (^__nonnull tagCallback)(int));

#endif /* ControlFileParserFast_h */
