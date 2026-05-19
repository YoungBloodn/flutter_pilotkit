import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_pilotkit_claw/src/core/flutter_pilotkit_configuration.dart';
import 'package:flutter_pilotkit_claw/src/matching/element_lookup.dart';
import 'package:flutter_pilotkit_claw/src/matching/widget_matcher.dart';

class TextEntryDriver {
  TextEntryDriver({
    required this.lookup,
    required this.configuration,
  });

  final ElementLookup lookup;
  final FlutterPilotKitConfiguration configuration;

  Future<void> enterText(WidgetMatcher matcher, String input) async {
    final element = lookup.find(matcher);
    if (element == null) {
      throw StateError('No text target matched ${matcher.toJson()}.');
    }
    final editable = _editableOf(element);
    if (editable == null) {
      throw StateError('Matched element is not an EditableText/TextField.');
    }

    editable.requestKeyboard();
    await Future<void>.delayed(const Duration(milliseconds: 40));
    editable.updateEditingValue(TextEditingValue(
      text: input,
      selection: TextSelection.collapsed(offset: input.length),
    ));
    await SystemChannels.textInput.invokeMethod<void>('TextInput.hide');
  }

  EditableTextState? _editableOf(Element element) {
    EditableTextState? result;
    void visit(Element current) {
      if (result != null) return;
      if (current is StatefulElement && current.state is EditableTextState) {
        result = current.state as EditableTextState;
        return;
      }
      current.visitChildren(visit);
    }

    visit(element);
    if (result != null) return result;

    final focused = FocusManager.instance.primaryFocus?.context;
    if (focused is Element) {
      visit(focused);
    }
    return result;
  }
}
