module {
  func.func @adjust(%x: i32) -> i32 {
    %zero = arith.constant 0 : i32
    %three = arith.constant 3 : i32
    %positive = arith.cmpi sgt, %x, %zero : i32
    cf.cond_br %positive, ^yes, ^no
  ^yes:
    %a = arith.addi %x, %three : i32
    cf.br ^join(%a : i32)
  ^no:
    %b = arith.subi %x, %three : i32
    cf.br ^join(%b : i32)
  ^join(%result: i32):
    func.return %result : i32
  }
}
