#include "llvm/IR/Constants.h"
#include "llvm/IR/Instructions.h"
#include "llvm/IR/Module.h"
#include "llvm/IR/Verifier.h"
#include "llvm/IRReader/IRReader.h"
#include "llvm/Support/SourceMgr.h"
#include "llvm/Support/raw_ostream.h"
using namespace llvm;

int main(int argc, char **argv) {
    if (argc != 2)
        return 1;
    LLVMContext context;
    SMDiagnostic error;
    auto module = parseIRFile(argv[1], error, context);
    if (!module) {
        error.print(argv[0], errs());
        return 1;
    }
    if (verifyModule(*module, &errs()))
        return 1;
    for (Function &f : *module)
        for (BasicBlock &block : f)
            for (auto it = block.begin(); it != block.end();) {
                Instruction &i = *it++;
                if (i.getOpcode() != Instruction::Add)
                    continue;
                auto *c = dyn_cast<ConstantInt>(i.getOperand(1));
                if (!c || !c->isZero())
                    continue;
                i.replaceAllUsesWith(i.getOperand(0));
                i.eraseFromParent();
            }
    if (verifyModule(*module, &errs()))
        return 1;
    module->print(outs(), nullptr);
}
