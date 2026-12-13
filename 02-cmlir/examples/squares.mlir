module {
  func.func @f(%x: i32) -> i32 {
    %v1 = arith.constant 0 : i32
    %v2 = arith.constant 0 : i32
    %v3 = arith.constant 1 : i32
    %v6 = scf.for %v4 = %v2 to %x step %v3 iter_args(%v5 = %v1) -> (i32) : i32 {
      %v7 = arith.muli %v4, %v4 : i32
      %v8 = arith.addi %v5, %v7 : i32
      scf.yield %v8 : i32
    }
    func.return %v6 : i32
  }
}
