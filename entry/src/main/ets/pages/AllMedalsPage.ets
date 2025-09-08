import router from '@ohos.router';
import { rdbStore } from '../entryability/EntryAbility';
import relationalStore from '@ohos.data.relationalStore';

interface MedalInfo {
  awardId: number;
  name: string;
  desc: string;
  target: number;
  unit: string;
  image: string;
  progress: number;
  isEarned: boolean;
  earnedDate?: string;
}

interface UserAwardMapValue {
  progress: number;
  isEarned: boolean;
  earnedDate?: string;
}

@Entry
@Component
struct AllMedalsPage {
  @State userId: number = 0;
  @State allMedals: MedalInfo[] = [];
  @State medalRows: MedalInfo[][] = [];
  @State from: string = 'summary'; // 新增，默认来源

  aboutToAppear() {
    const params = router.getParams() as Record<string, string>;
    if (params && params.userId) {
      this.userId = Number(params.userId);
    }
    if (params && typeof params.from === 'string') {
      this.from = params.from;
    }
    this.loadAllMedals();
  }

  private async loadAllMedals() {
    if (!rdbStore || !this.userId) return;
    let awards: MedalInfo[] = [];
    let predicates = new relationalStore.RdbPredicates('awards');
    const resultSet = await rdbStore.query(predicates);
    while (resultSet.goToNextRow()) {
      awards.push({
        awardId: resultSet.getLong(resultSet.getColumnIndex('award_id')),
        name: resultSet.getString(resultSet.getColumnIndex('award_name')),
        desc: resultSet.getString(resultSet.getColumnIndex('award_description')),
        target: resultSet.getLong(resultSet.getColumnIndex('target_value')),
        unit: resultSet.getString(resultSet.getColumnIndex('target_unit')),
        image: resultSet.getString(resultSet.getColumnIndex('image_path')),
        progress: 0,
        isEarned: false,
        earnedDate: ''
      } as MedalInfo);
    }
    resultSet.close();
    // 查询用户奖章进度
    let predicates2 = new relationalStore.RdbPredicates('user_awards');
    predicates2.equalTo('user_id', this.userId);
    const resultSet2 = await rdbStore.query(predicates2);
    let userAwardMap: Record<number, UserAwardMapValue> = {};
    while (resultSet2.goToNextRow()) {
      const awardId = resultSet2.getLong(resultSet2.getColumnIndex('award_id'));
      userAwardMap[awardId] = {
        progress: resultSet2.getLong(resultSet2.getColumnIndex('current_progress')),
        isEarned: resultSet2.getLong(resultSet2.getColumnIndex('is_earned')) === 1,
        earnedDate: resultSet2.getString(resultSet2.getColumnIndex('earned_date'))
      };
    }
    resultSet2.close();
    // 合并进度
    for (let medal of awards) {
      if (userAwardMap[medal.awardId]) {
        medal.progress = userAwardMap[medal.awardId].progress;
        medal.isEarned = userAwardMap[medal.awardId].isEarned;
        medal.earnedDate = userAwardMap[medal.awardId].earnedDate;
      }
    }
    this.allMedals = [...awards];
    // 恢复为已获得+未获得奖章都分组展示
    let earned = this.allMedals.filter(m => m.isEarned).sort((a, b) => {
      if (a.earnedDate && b.earnedDate) {
        return new Date(a.earnedDate).getTime() - new Date(b.earnedDate).getTime();
      }
      return 0;
    });
    let notEarned = this.allMedals.filter(m => !m.isEarned);
    let allSorted = [...earned, ...notEarned];
    let rows: MedalInfo[][] = [];
    for (let i = 0; i < allSorted.length; i += 2) {
      rows.push([allSorted[i], allSorted[i + 1]].filter(Boolean));
    }
    this.medalRows = rows;
  }

  build() {
    Column() {
      // 顶部返回栏（两行）
      // 第一行：返回区域
      Row() {
        Image($r('app.media.icon_back'))
          .width(24)
          .height(24)
          .margin({ right: 4 });
        Text(this.from === 'category' ? '奖章' : '奖章')
          .fontColor('#AFFF2F')
          .fontSize(16)
          .fontWeight(FontWeight.Medium);
      }
      .onClick(() => router.back())
      .margin({ top: 32, left: 16 });
      // 第二行："全部奖章"大标题
      Text('全部奖章')
        .fontColor(Color.White)
        .fontSize(32)
        .fontWeight(FontWeight.Bold)
        .alignSelf(ItemAlign.Start)
        .margin({ top: 16, bottom: 4, left: 35 });

      // 一行两个奖章卡片
      ForEach(this.medalRows, (row: MedalInfo[], rowIdx: number) => {
        Row() {
          ForEach(row, (medal: MedalInfo, colIdx: number) => {
            Column() {
              // 顶部状态
              Text(medal.isEarned ? '已获得奖章' : '未获得奖章')
                .fontSize(18)
                .fontColor(medal.isEarned ? '#AFFF2F' : Color.Gray)
                .fontWeight(FontWeight.Bold)
                .margin({ top: 12, bottom: 8 });
              // 大图标
              Image($rawfile(medal.image))
                .width(100)
                .height(100)
                .margin({ top: 0, bottom: 8 })
                .alignSelf(ItemAlign.Center);
              // 名称和描述
              Text(medal.name)
                .fontSize(20)
                .fontWeight(FontWeight.Bold)
                .fontColor(medal.isEarned ? Color.White : Color.Gray)
                .margin({ top: 2 })
                .alignSelf(ItemAlign.Center);
              Text(medal.desc)
                .fontSize(16)
                .fontColor(medal.isEarned ? Color.White : Color.Gray)
                .margin({ top: 2, bottom: 2 })
                .alignSelf(ItemAlign.Center);
              // 获得时间
              if (medal.isEarned && medal.earnedDate) {
                Text(`获得时间：${medal.earnedDate.split('T')[0]}`)
                  .fontSize(14)
                  .fontColor(Color.Gray)
                  .margin({ top: 2, bottom: 8 })
                  .alignSelf(ItemAlign.Center);
              }
            }
            .backgroundColor('#222225')
            .borderRadius(20)
            .margin({ left: 10, right: 6, top: 8 })
            .width('45%')
            .height(220);
          });
          if (row.length < 2) {
            Blank()
              .width('45%')
              .margin({ left: 6, right: 6, top: 8 });
          }
        }
        .width('100%')
        .padding({ left: 6, right: 6 });
      });
      Blank();
    }
    .alignItems(HorizontalAlign.Start)
    .width('100%')
    .height('100%')
    .backgroundColor(Color.Black);
  }
} 