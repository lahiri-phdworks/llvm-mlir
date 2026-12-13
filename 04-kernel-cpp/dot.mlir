func.func @dot(%a: memref<?xi32>, %b: memref<?xi32>) -> i32
    attributes {llvm.emit_c_interface} {
  %lo = arith.constant 0 : index
  %one = arith.constant 1 : index
  %four = arith.constant 4 : index
  %n = memref.dim %a, %lo : memref<?xi32>
  %tail = arith.remui %n, %four : index
  %end = arith.subi %n, %tail : index
  %zeros = arith.constant dense<0> : vector<4xi32>
  %lanes = scf.for %i = %lo to %end step %four
      iter_args(%s = %zeros) -> (vector<4xi32>) {
    %u = vector.load %a[%i] : memref<?xi32>, vector<4xi32>
    %v = vector.load %b[%i] : memref<?xi32>, vector<4xi32>
    %p = arith.muli %u, %v : vector<4xi32>
    %next = arith.addi %s, %p : vector<4xi32>
    scf.yield %next : vector<4xi32>
  }
  %partial = vector.reduction <add>, %lanes : vector<4xi32> into i32
  %result = scf.for %j = %end to %n step %one
      iter_args(%acc = %partial) -> (i32) {
    %x = memref.load %a[%j] : memref<?xi32>
    %y = memref.load %b[%j] : memref<?xi32>
    %xy = arith.muli %x, %y : i32
    %sum = arith.addi %acc, %xy : i32
    scf.yield %sum : i32
  }
  func.return %result : i32
}
