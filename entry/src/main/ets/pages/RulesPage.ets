import { router } from '@kit.ArkUI';
import { common } from '@kit.AbilityKit';
import { HomeStore } from '../viewmodel/HomeStore';
import { RuleCard } from '../components/RuleCard';
import { AutomationRule } from '../model/Types';

@Entry
@Component
struct RulesPage {
  @State rules: AutomationRule[] = [];
  private timerId: number = -1;

  aboutToAppear(): void {
    HomeStore.getInstance().init(getContext(this) as common.Context).then(() => {
      HomeStore.getInstance().startSimulation();
      this.refresh();
    }).catch(() => {
      this.refresh();
    });
    this.refresh();
    this.timerId = setInterval(() => this.refresh(), 1000);
  }

  aboutToDisappear(): void {
    if (this.timerId !== -1) {
      clearInterval(this.timerId);
    }
  }

  refresh(): void {
    this.rules = HomeStore.getInstance().getRules().slice();
  }

  build() {
    Column({ space: 14 }) {
      Row() {
        Button('返回')
          .fontSize(13)
          .height(34)
          .backgroundColor('#E5E7EB')
          .fontColor('#111827')
          .onClick(() => router.back())
        Text('场景规则编排')
          .fontSize(20)
          .fontWeight(FontWeight.Bold)
          .layoutWeight(1)
          .textAlign(TextAlign.Center)
        Button('新建')
          .fontSize(13)
          .height(34)
          .backgroundColor('#0F766E')
          .fontColor(Color.White)
          .onClick(() => router.pushUrl({ url: 'pages/RuleEditPage' }))
      }
      .width('100%')

      List({ space: 12 }) {
        ForEach(this.rules, (rule: AutomationRule) => {
          ListItem() {
            RuleCard({
              rule,
              onToggle: (id: string, enabled: boolean) => {
                HomeStore.getInstance().setRuleEnabled(id, enabled).then(() => this.refresh());
              },
              onEdit: (id: string) => {
                router.pushUrl({ url: 'pages/RuleEditPage', params: { ruleId: id } });
              },
              onDelete: (id: string) => {
                HomeStore.getInstance().deleteRule(id).then(() => this.refresh());
              }
            })
          }
        }, (rule: AutomationRule) => rule.id)
      }
      .layoutWeight(1)
      .width('100%')
      .scrollBar(BarState.Off)
    }
    .width('100%')
    .height('100%')
    .padding(18)
    .backgroundColor('#F3F4F6')
  }
}
