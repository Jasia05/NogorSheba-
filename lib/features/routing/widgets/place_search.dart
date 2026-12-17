import 'package:flutter/material.dart';
import '../../../config/design_tokens.dart';
import '../../../l10n/l10n.dart';
import '../controllers/planner.dart';
import '../models/route_data.dart';
import 'route_cards.dart';

class PlaceSearch extends StatefulWidget {
  final Planner model;
  final ValueChanged<Place> choose;
  const PlaceSearch(this.model, this.choose, {super.key});
  @override
  State<PlaceSearch> createState() => _SearchState();
}

class _SearchState extends State<PlaceSearch> {
  final field = TextEditingController();
  @override
  void dispose() {
    field.dispose();
    super.dispose();
  }

  void submit() {
    FocusScope.of(context).unfocus();
    widget.model.search(field.text);
  }

  @override
  Widget build(BuildContext context) {
    final m = widget.model;
    final l = context.l10n;
    return ListView(padding: Space.page, children: [
      Text(m.target == Stop.start ? l.srStart : l.srEnd,
          style: const TextStyle(fontWeight: FontWeight.bold)),
      if (!m.searchAvailable) ...[
        Text(l.srDisabled),
        Text(l.srMapOnly)
      ] else ...[
        Text(l.srNotice),
        TextField(
            controller: field,
            maxLength: 80,
            autocorrect: false,
            enableSuggestions: false,
            textInputAction: TextInputAction.search,
            decoration: InputDecoration(labelText: l.srPublic),
            onChanged: (_) => m.edit(),
            onSubmitted: (_) => submit()),
        FilledButton.icon(
            onPressed: m.searching ? null : submit,
            icon: const Icon(Icons.search),
            label: Text(l.srSubmit)),
        if (m.searching)
          LinearProgressIndicator(semanticsLabel: l.srSearching)
        else if (m.searchProblem != null)
          Text(issue(l, m.searchProblem!))
        else if (m.submitted && m.results.isEmpty)
          Text(l.srEmpty),
        TextButton(onPressed: m.stopSearch, child: Text(l.srStopSearch)),
        for (final result in m.results)
          ListTile(
              leading: const Icon(Icons.place),
              title: Text(result.name),
              onTap: () => widget.choose(result)),
      ]
    ]);
  }
}
