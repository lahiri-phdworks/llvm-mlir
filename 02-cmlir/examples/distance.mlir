module {
  func.func @f(%x: i32) -> i32 {
    %v1 = arith.constant 4 : i32
    %v2 = arith.subi %x, %v1 : i32
    %v3 = arith.muli %v2, %v2 : i32
    func.return %v3 : i32
  }
}
