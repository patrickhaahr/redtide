target datalayout = "e-m:e-p:32:32-p10:8:8-p20:8:8-i64:64-i128:128-n32:64-S128-ni:1:10:20"
target triple = "wasm32-unknown-unknown"

define i32 @plain.anytrue(<16 x i8> %lanes) {
  %bits = bitcast <16 x i8> %lanes to i128
  %any = icmp ne i128 %bits, 0
  %result = zext i1 %any to i32
  ret i32 %result
}

define i32 @plain.alltrue(<16 x i8> %lanes) {
  %zeros = icmp eq <16 x i8> %lanes, zeroinitializer
  %mask = bitcast <16 x i1> %zeros to i16
  %all = icmp eq i16 %mask, 0
  %result = zext i1 %all to i32
  ret i32 %result
}

define i32 @plain.bitmask(<16 x i8> %lanes) {
  %signs = icmp slt <16 x i8> %lanes, zeroinitializer
  %mask = bitcast <16 x i1> %signs to i16
  %result = zext i16 %mask to i32
  ret i32 %result
}

define <16 x i8> @plain.swizzle(<16 x i8> %lanes, <16 x i8> %indices) noinline {
entry:
  br label %lane
lane:
  %at = phi i32 [ 0, %entry ], [ %next, %lane ]
  %built = phi <16 x i8> [ zeroinitializer, %entry ], [ %result, %lane ]
  %index = extractelement <16 x i8> %indices, i32 %at
  %low = and i8 %index, 15
  %picked = extractelement <16 x i8> %lanes, i8 %low
  %inside = icmp ult i8 %index, 16
  %value = select i1 %inside, i8 %picked, i8 0
  %result = insertelement <16 x i8> %built, i8 %value, i32 %at
  %next = add i32 %at, 1
  %done = icmp eq i32 %next, 16
  br i1 %done, label %finish, label %lane
finish:
  ret <16 x i8> %result
}

define ptr @_emscripten_memcpy_bulkmem(ptr %to, ptr %from, i32 %size) "no-builtins" {
start:
  %end = and i32 %size, -8
  br label %words

words:
  %at = phi i32 [ 0, %start ], [ %after, %word ]
  %more = icmp ult i32 %at, %end
  br i1 %more, label %word, label %tail

word:
  %source = getelementptr i8, ptr %from, i32 %at
  %target = getelementptr i8, ptr %to, i32 %at
  %value = load i64, ptr %source, align 1
  store i64 %value, ptr %target, align 1
  %after = add i32 %at, 8
  br label %words

tail:
  %last = phi i32 [ %end, %words ], [ %next, %byte ]
  %left = icmp ult i32 %last, %size
  br i1 %left, label %byte, label %done

byte:
  %single = getelementptr i8, ptr %from, i32 %last
  %slot = getelementptr i8, ptr %to, i32 %last
  %piece = load i8, ptr %single
  store i8 %piece, ptr %slot
  %next = add i32 %last, 1
  br label %tail

done:
  ret ptr %to
}
