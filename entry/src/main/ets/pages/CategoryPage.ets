import { CommonConstants } from '../common/CommonConstants';
import { UserProfile, Activity, Award, UserAward } from './Index';
import { router } from '@kit.ArkUI';

interface CategoryItem {
  name: string;
  icon: Resource;
}

@Component
export struct CategoryPage {
  @Prop userProfiles: UserProfile[] = [];
  @Prop activities: Activity[] = [];
  @Prop awards: Award[] = [];
  @Prop userAwards: UserAward[] = [];
  private userId =1;
  build() {
    Scroll() {
      Column() {
        Text('所有类别')
          .fontColor(Color.White)
          .fontSize(30)
          .fontWeight(FontWeight.Bold)
          .width('100%')
          .textAlign(TextAlign.Start)
          .padding({ left: 16, top: 10, bottom: 20 });

        List() {
          ForEach([
            { name: '健身圆环', icon: $r('app.media.icon_fitness_ring') },
            { name: '步数', icon: $r('app.media.icon_steps') },
            { name: '训练与练习', icon: $r('app.media.icon_training') },
            { name: '趋势', icon: $r('app.media.icon_trend') },
            { name: '奖章', icon: $r('app.media.icon_award') },
            { name: '跑步', icon: $r('app.media.icon_running') },
            { name: '单车', icon: $r('app.media.icon_cycling') },
            { name: '游泳', icon: $r('app.media.icon_swimming') },
            { name: '徒步', icon: $r('app.media.icon_hiking') },
            { name: '步行', icon: $r('app.media.icon_walking') },
            { name: '正念', icon: $r('app.media.icon_mindfulness') },
          ], (item: CategoryItem) => {
            ListItem() {
              Row() {
                Image(item.icon)
                  .width(20)
                  .height(20)
                  .margin({ right: 12 });
                Text(item.name)
                  .fontSize(18)
                  .fontWeight(FontWeight.Medium)
                  .fontColor(Color.White);
                Blank();
                Image($r('app.media.icon_arrow_right')) // 修正：使用 icon_arrow_right
                  .width(20)
                  .height(20);
              }
              .onClick(()=>{
                if (item.name === '训练与练习') {
                  router.pushUrl({ url: 'pages/TrainingPracticePage', params: { from: 'category' } });
                } else if (item.name === '奖章') {
                  router.pushUrl({ url: 'pages/MedalPage', params: { from: 'category' } });
                } else if (item.name === '步数' || item.name === '徒步' || item.name === '步行') {
                  router.pushUrl({ url: 'pages/StepDetailPage' });
                } else if (item.name === '跑步') {
                  router.pushUrl({ url: 'pages/RunningDetailPage' });
                } else {
                  router.pushUrl({
                    url: 'pages/ActivityDetailPage',
                    params: {
                      userId:this.userId
                    }
                  })
                }
              })
              .width('100%')
              .padding(5)
              .backgroundColor('#333333')
              .borderRadius(5);
            }
            .margin({ bottom: CommonConstants.ITEM_MARGIN });
          })
        }
        .width('100%')
        .listDirection(Axis.Vertical) // 修正：Axis.Y 改为 Axis.Vertical
        .scrollBar(BarState.Off)
        .padding({ left: 16, right: 16 });

      }
      .width('100%')
      .height('100%')
      .alignItems(HorizontalAlign.Start);
    }
    .height('100%')
    .width('100%')
    .scrollBar(BarState.Auto)
    .scrollable(ScrollDirection.Vertical)
    .backgroundColor(Color.Black);
  }
}

@Entry
@Component
struct CategoryPageEntry {
  build() {
    Column() {
      CategoryPage()
    }
    .width('100%')
    .height('100%')
  }
}