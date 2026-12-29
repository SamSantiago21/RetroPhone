import 'package:material_ui/material_ui.dart';

import '../theme/lcd_theme.dart';
import 'app_info.dart';

class AboutScreen extends StatefulWidget {
  const AboutScreen({super.key, required this.licenceSource});

  final FontLicenceSource licenceSource;

  static const Key loadingKey = Key('about-licence-loading');
  static const Key errorKey = Key('about-licence-error');
  static const Key licenceKey = Key('about-licence-text');
  static const Key scrollKey = Key('about-scroll');

  @override
  State<AboutScreen> createState() => _AboutScreenState();
}

class _AboutScreenState extends State<AboutScreen> {
  late final Future<String> _licence;

  @override
  void initState() {
    super.initState();
    _licence = Future<String>.sync(widget.licenceSource.load);
  }

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      key: AboutScreen.scrollKey,
      padding: const EdgeInsets.fromLTRB(16, 20, 16, 24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const _AboutField(label: 'NAME', value: AppInfo.name),
          const _AboutField(label: 'VERSION', value: AppInfo.version),
          const SizedBox(height: 20),
          Text(
            'FONT LICENCE',
            style: LcdTheme.style(context, LcdTypography.aboutHeading),
          ),
          const SizedBox(height: 8),
          FutureBuilder<String>(
            future: _licence,
            builder: (context, snapshot) {
              if (snapshot.hasError) {
                return Text(
                  'FONT LICENCE UNAVAILABLE',
                  key: AboutScreen.errorKey,
                  style: LcdTheme.style(context, LcdTypography.message),
                );
              }
              if (!snapshot.hasData) {
                return Text(
                  'LOADING',
                  key: AboutScreen.loadingKey,
                  style: LcdTheme.style(context, LcdTypography.message),
                );
              }
              return Text(
                snapshot.data!,
                key: AboutScreen.licenceKey,
                style: LcdTheme.style(context, LcdTypography.licence),
              );
            },
          ),
        ],
      ),
    );
  }
}

class _AboutField extends StatelessWidget {
  const _AboutField({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    final colors = LcdTheme.of(context);
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(vertical: 10),
      decoration: BoxDecoration(
        border: Border(bottom: BorderSide(color: colors.ink, width: 1)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(label, style: LcdTheme.style(context, LcdTypography.aboutLabel)),
          const SizedBox(height: 6),
          Text(value, style: LcdTheme.style(context, LcdTypography.aboutValue)),
        ],
      ),
    );
  }
}
