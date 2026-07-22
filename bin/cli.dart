import 'dart:io';

import 'package:bili_novel_packer/cli.dart';

Future<void> main(List<String> args) async {
  exitCode = await runCli(args);
}
