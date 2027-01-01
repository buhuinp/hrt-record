import 'package:flutter/widgets.dart';
import 'package:prism_ui/prism_ui.dart';

import '../pk.dart';
import '../store.dart';
import '../ui.dart';

class PkSettingsPage extends StatefulWidget {
  const PkSettingsPage({super.key});

  @override
  State<PkSettingsPage> createState() => _PkSettingsPageState();
}

class _PkSettingsPageState extends State<PkSettingsPage> {
  void _change(void Function(PkParams p) fn, {bool save = true}) {
    final store = HrtStore.instance;
    fn(store.pk);
    setState(() {});
    store.updatePkLive(store.pk);
    if (save) store.save();
  }

  Widget _row(String label, String desc, double value, double min, double max,
      ValueChanged<double> onChanged) {
    return CardBox(
      padding: const EdgeInsets.all(14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(label,
                    style: AppTextStyle.subheadline.of(context, emphasized: true)),
              ),
              Text(value.toStringAsFixed(4), style: AppTextStyle.footnote.of(context)),
            ],
          ),
          const SizedBox(height: 2),
          Text(desc,
              style: AppTextStyle.caption1
                  .of(context)
                  .copyWith(color: context.colorScheme.onSurfaceVariant)),
          Slider(
            value: value.clamp(min, max).toDouble(),
            min: min,
            max: max,
            onChanged: onChanged,
            onChangeEnd: (_) => HrtStore.instance.save(),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final store = HrtStore.instance;
    return AnimatedBuilder(
      animation: store,
      builder: (context, _) {
        final p = store.pk;
        return ListView(
          padding: EdgeInsets.fromLTRB(
              16, context.contentTopPadding, 16, context.bottomInset + 24),
          children: [
            CardBox(
              padding: const EdgeInsets.all(16),
              child: Text(
                '移植自 Kira 的 PK 参数 / 校准设置。修改后会立即作用于血药曲线估算；默认值来自功能基础 Transgender-HRT-Tracker。',
                style: AppTextStyle.footnote.of(context),
              ),
            ),
            _row('雌二醇清除率 e2_kClear', '非注射途径，默认 0.41 /h', p.e2Clear, 0.1, 1.0,
                (v) => _change((x) => x.e2Clear = v, save: false)),
            _row('注射清除率 e2_kClearInj', '注射途径，默认 0.041 /h', p.e2ClearInj, 0.005, 0.1,
                (v) => _change((x) => x.e2ClearInj = v, save: false)),
            _row('口服生物利用度 e2_oral_bio', '默认 0.03', p.oralBio, 0.005, 0.15,
                (v) => _change((x) => x.oralBio = v, save: false)),
            _row('凝胶手臂吸收 e2_gel_arm', '默认 0.05', p.gelArm, 0.01, 0.2,
                (v) => _change((x) => x.gelArm = v, save: false)),
            _row('凝胶大腿吸收 e2_gel_thigh', '默认 0.05', p.gelThigh, 0.01, 0.2,
                (v) => _change((x) => x.gelThigh = v, save: false)),
            _row('凝胶阴囊吸收 e2_gel_scrotal', '默认 0.25', p.gelScrotal, 0.05, 0.6,
                (v) => _change((x) => x.gelScrotal = v, save: false)),
            SecondaryButton(
              label: '恢复默认参数',
              onPressed: () {
                store.pk = PkParams();
                store.updatePkLive(store.pk);
                store.save();
                setState(() {});
              },
            ),
          ],
        );
      },
    );
  }
}
