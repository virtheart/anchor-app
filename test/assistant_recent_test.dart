import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:anchor_app/core/app_settings.dart';

void main() {
  test('助手对话历史持久化：去重、上限 6 条并跨实例恢复', () async {
    SharedPreferences.setMockInitialValues(<String, Object>{});
    final SharedPreferences prefs = await SharedPreferences.getInstance();
    final AppSettings settings = AppSettings(prefs: prefs);

    for (int i = 0; i < 7; i++) {
      settings.recordAssistantRecent('Question $i');
    }
    settings.recordAssistantRecent('Question 3');
    await Future<void>.delayed(const Duration(milliseconds: 20));

    expect(settings.assistantRecents, hasLength(6));
    expect(settings.assistantRecents.first.question, 'Question 3');
    expect(
      settings.assistantRecents.where(
        (AssistantRecentEntry entry) => entry.question == 'Question 3',
      ),
      hasLength(1),
    );
    expect(settings.assistantRecents.last.question, 'Question 1');

    final AppSettings reloaded = AppSettings(prefs: prefs);
    expect(
      reloaded.assistantRecents.map((AssistantRecentEntry e) => e.question),
      settings.assistantRecents.map((AssistantRecentEntry e) => e.question),
    );
    expect(
      reloaded.assistantRecents.first.at,
      settings.assistantRecents.first.at,
    );
  });
}
