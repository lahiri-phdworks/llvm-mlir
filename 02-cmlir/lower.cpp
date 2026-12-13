#include "mlir-c/IR.h"
#include "mlir/CAPI/IR.h"
#include "mlir/Conversion/ArithToLLVM/ArithToLLVM.h"
#include "mlir/Conversion/ControlFlowToLLVM/ControlFlowToLLVM.h"
#include "mlir/Conversion/ConvertToLLVM/ToLLVMPass.h"
#include "mlir/Conversion/FuncToLLVM/ConvertFuncToLLVM.h"
#include "mlir/Conversion/SCFToControlFlow/SCFToControlFlow.h"
#include "mlir/Dialect/Arith/IR/Arith.h"
#include "mlir/Dialect/ControlFlow/IR/ControlFlow.h"
#include "mlir/Dialect/Func/IR/FuncOps.h"
#include "mlir/Dialect/SCF/IR/SCF.h"
#include "mlir/Pass/PassManager.h"
#include "mlir/Target/LLVMIR/Dialect/Builtin/BuiltinToLLVMIRTranslation.h"
#include "mlir/Target/LLVMIR/Dialect/LLVMIR/LLVMToLLVMIRTranslation.h"
#include "mlir/Target/LLVMIR/Export.h"
#include "llvm/IR/Module.h"
#include "llvm/Support/FileSystem.h"
using namespace mlir;

static bool save(Operation *op, llvm::StringRef path) {
    std::error_code ec;
    llvm::raw_fd_ostream file(path, ec);
    if (ec) {
        llvm::errs() << path << ": " << ec.message() << "\n";
        return false;
    }
    op->print(file);
    file << "\n";
    file.flush();
    return !file.has_error();
}

int main(int argc, char **argv) {
    if (argc != 4) {
        llvm::errs() << "usage: lower input.mlir cfg.mlir low.mlir > result.ll\n";
        return 1;
    }
    DialectRegistry registry;
    registry.insert<arith::ArithDialect, func::FuncDialect, scf::SCFDialect, cf::ControlFlowDialect>();
    arith::registerConvertArithToLLVMInterface(registry);
    cf::registerConvertControlFlowToLLVMInterface(registry);
    registerConvertFuncToLLVMInterface(registry);
    registerConvertToLLVMDependentDialectLoading(registry);
    registerBuiltinDialectTranslation(registry);
    registerLLVMDialectTranslation(registry);
    MLIRContext context(registry);

    MlirModule handle = mlirModuleCreateParseFromFile(wrap(&context), mlirStringRefCreateFromCString(argv[1]));
    if (mlirModuleIsNull(handle))
        return 1;
    OwningOpRef<ModuleOp> module(unwrap(handle));
    if (!mlirOperationVerify(mlirModuleGetOperation(handle)))
        return 1;

    PassManager cfg(&context);
    cfg.addPass(createSCFToControlFlowPass());
    if (failed(cfg.run(*module)) || !save(*module, argv[2]))
        return 1;
    PassManager low(&context);
    low.addPass(createConvertToLLVMPass());
    if (failed(low.run(*module)) || !save(*module, argv[3]))
        return 1;

    llvm::LLVMContext target;
    auto result = translateModuleToLLVMIR(*module, target);
    if (!result)
        return 1;
    result->print(llvm::outs(), nullptr);
}
