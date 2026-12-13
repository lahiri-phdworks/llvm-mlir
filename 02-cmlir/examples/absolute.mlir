module {
  func.func @f(%x: i32) -> i32 {
    %v1 = arith.constant 0 : i32
    %v2 = arith.cmpi slt, %x, %v1 : i32
    %v3 = scf.if %v2 -> (i32) {
      %v4 = arith.constant 0 : i32
      %v5 = arith.subi %v4, %x : i32
      scf.yield %v5 : i32
    } else {
      scf.yield %x : i32
    }
    func.return %v3 : i32
  }
}
