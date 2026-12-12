import '/flutter_flow/flutter_flow_theme.dart';
import '/flutter_flow/flutter_flow_util.dart';
import '/flutter_flow/flutter_flow_widgets.dart';
import 'dart:ui';
import '/custom_code/widgets/index.dart' as custom_widgets;
import '/index.dart';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:provider/provider.dart';
import 'homeee_page_model.dart';
export 'homeee_page_model.dart';

class HomeeePageWidget extends StatefulWidget {
  const HomeeePageWidget({super.key});

  static String routeName = 'HomeeePage';
  static String routePath = '/homeeePage';

  @override
  State<HomeeePageWidget> createState() => _HomeeePageWidgetState();
}

class _HomeeePageWidgetState extends State<HomeeePageWidget> {
  late HomeeePageModel _model;

  final scaffoldKey = GlobalKey<ScaffoldState>();

  @override
  void initState() {
    super.initState();
    _model = createModel(context, () => HomeeePageModel());
  }

  @override
  void dispose() {
    _model.dispose();

    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: () {
        FocusScope.of(context).unfocus();
        FocusManager.instance.primaryFocus?.unfocus();
      },
      child: Scaffold(
        key: scaffoldKey,
        backgroundColor: FlutterFlowTheme.of(context).primaryBackground,
        body: Column(
          mainAxisSize: MainAxisSize.max,
          children: [
            Expanded(
              child: Container(
                width: double.infinity,
                height: double.infinity,
                child: custom_widgets.A320InstructorHomeWidget(
                  width: double.infinity,
                  height: double.infinity,
                  onSystemLimitationsTap: () async {
                    context.pushNamed(LimitionMENUWidget.routeName);
                  },
                  onSystemsArchitectureTap: () async {
                    context.pushNamed(PdfsysWidget.routeName);
                  },
                  onTechnicalNotesTap: () async {
                    context.pushNamed(PdftechnicalnotesWidget.routeName);
                  },
                  onDispatchCalculatorTap: () async {
                    context.pushNamed(BreifingMENUWidget.routeName);
                  },
                  onInteractiveFlightDeckTap: () async {
                    context.pushNamed(WebviewVirtualCockpitWidget.routeName);
                  },
                  onPanelFamiliarizationTap: () async {
                    context.pushNamed(A320LayoutWidget.routeName);
                  },
                  onProficiencyExamTap: () async {
                    context.pushNamed(ExamWidget.routeName);
                  },
                  onPrivacyPolicyTap: () async {
                    await launchURL(
                        'https://doc-hosting.flycricket.io/a320-system-pro-privacy-policy/91b50769-8ed2-4833-a8f6-ce4c316ba063/privacy');
                  },
                  onTermsOfUseTap: () async {
                    await launchURL(
                        'https://doc-hosting.flycricket.io/b737-quiz-prep-terms-of-use/4d9984ca-1bdb-48ab-bd9a-2acc3bda36a4/terms');
                  },
                  onContactUsTap: () async {
                    await launchURL('https://discord.com/invite/3jJkuQeKaz');
                  },
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
