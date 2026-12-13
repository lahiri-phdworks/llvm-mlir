func.func @stencil(%a: memref<?xi32>, %out: memref<?xi32>)
    attributes {llvm.emit_c_interface} {
  %zero = arith.constant 0 : index
  %n = memref.dim %a, %zero : memref<?xi32>
  %two = arith.constant 2 : i32
  affine.for %i = 1 to affine_map<()[s0] -> (s0 - 1)>()[%n] {
    %left = affine.load %a[%i - 1] : memref<?xi32>
    %mid = affine.load %a[%i] : memref<?xi32>
    %right = affine.load %a[%i + 1] : memref<?xi32>
    %twice = arith.muli %two, %mid : i32
    %outer = arith.addi %left, %right : i32
    %diff = arith.subi %outer, %twice : i32
    affine.store %diff, %out[%i] : memref<?xi32>
  }
  func.return
}
