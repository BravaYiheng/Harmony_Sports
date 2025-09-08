import router from '@ohos.router';

@Entry
@Component
struct TrainingPracticePage {
  private from: string = 'summary'; // 默认来源

  aboutToAppear() {
    const params = router.getParams() as Record<string, string>;
    if (params && typeof params.from === 'string') {
      this.from = params.from;
    }
  }

  build() {
    Column() {
      // 顶部返回+所有类别/摘要
      Row() {
        Image($r('app.media.icon_back'))
          .width(28)
          .height(28);
        Text(this.from === 'category' ? '所有类别' : '摘要')
          .fontColor('#AFFF2F')
          .fontSize(18)
          .fontWeight(FontWeight.Medium)
          .margin({ left: 8 });
      }
      .onClick(() => {
        router.back();
      })
      .margin({ top: 32, left: 16 });

      // 大标题
      Text('训练与练习')
        .fontSize(32)
        .fontWeight(FontWeight.Bold)
        .fontColor(Color.White)
        .margin({ top: 32, left: 16 });

      // 全部按钮
      Button('全部')
        .width(90)
        .height(40)
        .fontSize(20)
        .fontColor(Color.Black)
        .backgroundColor('#AFFF2F')
        .borderRadius(20)
        .margin({ top: 32, left: 16 });
    }
    .alignItems(HorizontalAlign.Start)
    .width('100%')
    .height('100%')
    .backgroundColor(Color.Black);
  }
} 