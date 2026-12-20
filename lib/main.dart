import 'package:flutter/material.dart';
import 'package:school_erp_app/app/app.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  runApp(SchoolErpApp(dependencies: AppDependencies.create()));
}
