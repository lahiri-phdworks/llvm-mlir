func.func @f(%x: i32) -> i32 {
  %v0 = arith.constant 2 : i32
  %v1 = arith.constant 3 : i32
  %v2 = arith.muli %v0, %v1 : i32
  %v3 = arith.addi %x, %v2 : i32
  func.return %v3 : i32
}
