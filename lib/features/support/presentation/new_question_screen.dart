import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/localization/generated/app_localizations.dart';
import '../../../core/routing/app_routes.dart';
import '../../../shared/widgets/state_views.dart';
import '../../../shared/widgets/user_text.dart';
import '../../requests/application/requests_providers.dart';
import '../application/support_providers.dart';
import '../domain/support_request.dart';
import 'support_labels.dart';

/// A new question to the team. [orderId] comes from the order page.
class NewQuestionScreen extends ConsumerStatefulWidget {
  const NewQuestionScreen({this.orderId, this.topic, super.key});

  final String? orderId;
  final SupportTopic? topic;

  @override
  ConsumerState<NewQuestionScreen> createState() => _NewQuestionScreenState();
}

class _NewQuestionScreenState extends ConsumerState<NewQuestionScreen> {
  final GlobalKey<FormState> _form = GlobalKey<FormState>();
  final TextEditingController _text = TextEditingController();
  late SupportTopic? _topic =
      widget.topic ?? (widget.orderId == null ? null : SupportTopic.order);
  bool _busy = false;
  String? _error;

  @override
  void dispose() {
    _text.dispose();
    super.dispose();
  }

  Future<void> _send() async {
    final AppLocalizations l10n = AppLocalizations.of(context);
    if (!_form.currentState!.validate()) return;
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      final String id = await ref
          .read(supportRepositoryProvider)
          .create(_topic!, _text.text, orderId: widget.orderId);
      if (!mounted) return;
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(SnackBar(content: Text(l10n.helpSent)));
      context.pushReplacement(AppRoutes.helpRequest(id));
    } on Object catch (e) {
      if (!mounted) return;
      setState(() {
        _busy = false;
        _error = e is SupportFailure ? e.message(l10n) : l10n.errorGeneric;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final AppLocalizations l10n = AppLocalizations.of(context);
    final String? orderId = widget.orderId;
    final String? item = orderId == null
        ? null
        : ref.watch(requestProvider(orderId)).value?.item.name;
    return Scaffold(
      appBar: AppBar(title: Text(l10n.helpNew)),
      body: SafeArea(
        child: Form(
          key: _form,
          child: ListView(
            padding: const EdgeInsets.all(16),
            children: <Widget>[
              if (orderId != null) ...<Widget>[
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    const Icon(Icons.shopping_bag_outlined),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        item == null
                            ? l10n.helpAboutOrderNoName
                            : l10n.helpAboutOrder(UserText.isolate(item)),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 16),
              ],
              DropdownButtonFormField<SupportTopic>(
                initialValue: _topic,
                isExpanded: true,
                decoration: InputDecoration(labelText: l10n.helpTopic),
                items: <DropdownMenuItem<SupportTopic>>[
                  for (final SupportTopic t in SupportTopic.values)
                    DropdownMenuItem<SupportTopic>(
                      value: t,
                      child: Text(l10n.helpTopicName(t.name)),
                    ),
                ],
                onChanged: _busy
                    ? null
                    : (SupportTopic? t) => setState(() => _topic = t),
                validator: (SupportTopic? t) =>
                    t == null ? l10n.helpTopicRequired : null,
              ),
              const SizedBox(height: 16),
              TextFormField(
                controller: _text,
                enabled: !_busy,
                minLines: 4,
                maxLines: 10,
                maxLength: SupportRules.textMax,
                decoration: InputDecoration(
                  labelText: l10n.helpText,
                  helperText: l10n.helpTextHint,
                  helperMaxLines: 3,
                  alignLabelWithHint: true,
                ),
                validator: (String? v) => SupportRules.validText(v ?? '')
                    ? null
                    : l10n.helpTextInvalid,
              ),
              InlineError(_error),
              const SizedBox(height: 16),
              BusyButton(
                label: l10n.helpSend,
                busy: _busy,
                icon: Icons.send_outlined,
                onPressed: _send,
              ),
            ],
          ),
        ),
      ),
    );
  }
}
