define i32 @f(i32 %x) {
  %v0 = mul i32 2, 3
  %v1 = add i32 %x, %v0
  ret i32 %v1
}
