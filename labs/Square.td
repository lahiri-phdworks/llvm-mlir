include "mlir/IR/OpBase.td"
include "mlir/Interfaces/SideEffectInterfaces.td"
include "mlir/Interfaces/InferTypeOpInterface.td"

def Study_Dialect : Dialect {
  let name = "study";
  let cppNamespace = "::study";
}

def Study_SquareOp : Op<Study_Dialect, "square",
                        [Pure, SameOperandsAndResultType]> {
  let summary = "Multiply an i32 by itself modulo 2^32";
  let arguments = (ins I32:$input);
  let results = (outs I32:$result);
  let assemblyFormat = "$input attr-dict `:` type($input)";
}
