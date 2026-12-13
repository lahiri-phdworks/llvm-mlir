module {
  func.func @f(%x: i32) -> i32 {
    %v1 = arith.constant 3 : i32
    %v2 = arith.muli %v1, %x : i32
    %v3 = arith.constant 2 : i32
    %v4 = arith.addi %v2, %v3 : i32
    func.return %v4 : i32
  }
}
