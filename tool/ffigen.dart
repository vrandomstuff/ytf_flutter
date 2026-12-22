import 'dart:io';

import 'package:ffigen/ffigen.dart';

Future<void> main() async {
  final packageRoot = Platform.script.resolve('../');
  final header = packageRoot.resolve(
    'submodules/ytf-rocket/crates/ytf-core/include/ytfCore.h',
  );
  final generator = FfiGenerator(
    // Required. Output path for the generated bindings.
    output: Output(
      dart: DartOutput(path: packageRoot.resolve('lib/ytfCore.g.dart')),
      style: const DynamicLibraryBindings(wrapperName: 'YtfCore'),
    ),
    input: Input(
      entryPoints: [header],
      // Only parse this header; skip transitively included system headers.
      include: (uri) => uri.pathSegments.isNotEmpty && uri.pathSegments.last == 'ytfCore.h',
    ),
    visitors: [
      _IncludeAll(),
    ],
  );
  await generator.generate();
}

final class _IncludeAll extends Visitor {
  _IncludeAll() : super.base();

  @override
  void visitFunc(Func node) => node.isIncluded = true;
  @override
  void visitStruct(Struct node) => node.isIncluded = true;
  @override
  void visitUnion(Union node) => node.isIncluded = true;
  @override
  void visitEnum(EnumClass node) => node.isIncluded = true;
  @override
  void visitGlobal(Global node) => node.isIncluded = true;
  @override
  void visitMacro(MacroConstant node) => node.isIncluded = true;
  @override
  void visitUnnamedEnumConstant(UnnamedEnumConstant node) => node.isIncluded = true;
}
