#include "llvm/IR/Instructions.h"
#include "llvm/IR/Module.h"
#include "llvm/IRReader/IRReader.h"
#include "llvm/Support/SourceMgr.h"
#include "llvm/Support/raw_ostream.h"

using namespace llvm;

int main(int argc, char **argv) {
    if (argc != 2) {
        errs() << "Usage: inspect file.ll\n";
        return 1;
    }
    LLVMContext context;
    SMDiagnostic error;
    auto module = parseIRFile(argv[1], error, context);
    if (!module) {
        error.print(argv[0], errs());
        return 1;
    }
    for (Function &function : *module) {
        if (function.isDeclaration())
            continue;
        outs() << function.getName() << " has " << function.size() << " blocks\n";
        for (BasicBlock &block : function) {
            block.printAsOperand(outs(), false);
            outs() << "\n";
            for (Instruction &inst : block) {
                outs() << "  " << inst.getOpcodeName() << "  uses=" << inst.getNumUses() << "\n";
                if (auto *phi = dyn_cast<PHINode>(&inst)) {
                    for (unsigned i = 0; i < phi->getNumIncomingValues(); ++i) {
                        outs() << "    from ";
                        phi->getIncomingBlock(i)->printAsOperand(outs(), false);
                        outs() << " take ";
                        phi->getIncomingValue(i)->printAsOperand(outs(), false);
                        outs() << "\n";
                    }
                }
            }
        }
    }
}
