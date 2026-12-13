func.func @sum(%n: index) -> i32 {
  %lo = arith.constant 0 : index
  %step = arith.constant 1 : index
  %zero = arith.constant 0 : i32
  %total = scf.for %i = %lo to %n step %step
      iter_args(%s = %zero) -> (i32) {
    %v = arith.index_cast %i : index to i32
    %next = arith.addi %s, %v : i32
    scf.yield %next : i32
  }
  func.return %total : i32
}
