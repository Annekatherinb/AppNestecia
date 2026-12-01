import 'package:flutter/material.dart';
import '../services/api_service.dart';
import '../l10n/app_localizations.dart';
import 'engine.dart';

void openAssistant(BuildContext context) {
  showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    builder: (context) => Padding(
      padding: EdgeInsets.only(bottom: MediaQuery.viewInsetsOf(context).bottom),
      child: FractionallySizedBox(
        heightFactor: 0.8,
        child: const AssistantPanel(),
      ),
    ),
  );
}

class AssistantButton extends StatelessWidget {
  const AssistantButton({super.key});
  @override
  Widget build(BuildContext context) => IconButton(
    tooltip: AppLocalizations.of(context)!.help,
    onPressed: () => openAssistant(context),
    icon: const Icon(Icons.help_outline),
  );
}

class AssistantPanel extends StatefulWidget {
  const AssistantPanel({super.key});
  @override
  State<AssistantPanel> createState() => _AssistantPanelState();
}

class _AssistantPanelState extends State<AssistantPanel> {
  final input = TextEditingController();
  final engine = RuleBasedAssistantEngine();
  final messages = <({String text, bool mine})>[];
  bool busy = false, disclosed = false;
  String? retry;
  @override
  void initState() {
    super.initState();
    ApiService().sessionGeneration.addListener(_clearSession);
  }

  void _clearSession() {
    setState(() { messages.clear(); input.clear(); disclosed=false; retry=null; busy=false; });
  }

  @override
  void dispose() {
    ApiService().sessionGeneration.removeListener(_clearSession);
    input.dispose();
    super.dispose();
  }

  Future<void> send(String text) async {
    if (text.trim().isEmpty || busy) return;
    final l = AppLocalizations.of(context)!;
    setState(() {
      messages.add((text: text, mine: true));
      busy = true;
      retry = null;
    });
    input.clear();
    final api = ApiService();
    final generation = api.sessionGeneration.value;
    final result = await engine.reply(text, (
      strings: l,
      curves: api.getCusum,
      metrics: api.getMetrics,
    ));
    if (!mounted || api.sessionGeneration.value != generation) return;
    setState(() {
      messages.add((
        text:
            result.text +
            (result.curve && !disclosed ? '\n\n${l.disclaimer}' : ''),
        mine: false,
      ));
      disclosed |= result.curve;
      busy = false;
      retry = result.retry ? text : null;
    });
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context)!;
    return Padding(
      padding: const EdgeInsets.all(12),
      child: Column(
        children: [
          Row(
            children: [
              Expanded(child: Text(l.help)),
              IconButton(
                tooltip: l.reset,
                onPressed: busy
                    ? null
                    : () {
                        setState(() {
                          messages.clear();
                          retry = null;
                        });
                      },
                icon: const Icon(Icons.restart_alt),
              ),
              const CloseButton(),
            ],
          ),
          Expanded(
            child: ListView(
              reverse: true,
              children: [
                for (final message in messages.reversed)
                  Align(
                    alignment: message.mine
                        ? Alignment.centerRight
                        : Alignment.centerLeft,
                    child: Card(
                      child: Padding(
                        padding: const EdgeInsets.all(12),
                        child: Text(message.text),
                      ),
                    ),
                  ),
                Text(l.welcome),
              ],
            ),
          ),
          Wrap(
            children: [
              for (final question in [l.registerCase, 'CUSUM', l.curves])
                ActionChip(
                  label: Text(question),
                  onPressed: busy ? null : () => send(question),
                ),
              if (retry != null)
                ActionChip(label: Text(l.retry), onPressed: () => send(retry!)),
            ],
          ),
          TextField(
            controller: input,
            onSubmitted: send,
            decoration: InputDecoration(
              labelText: l.ask,
              suffixIcon: IconButton(
                tooltip: l.send,
                onPressed: busy ? null : () => send(input.text),
                icon: const Icon(Icons.send),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
