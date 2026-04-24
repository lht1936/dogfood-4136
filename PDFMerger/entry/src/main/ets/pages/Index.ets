import common from '@ohos.app.ability.common';
import promptAction from '@ohos.promptAction';
import { PDFFileInfo, PDFMerger, PDFMergeResult } from '../utils/PDFMerger';

@Entry
@Component
struct Index {
  @State pdfFiles: PDFFileInfo[] = [];
  @State outputFileName: string = 'merged';
  @State isMerging: boolean = false;
  @State mergeResult: PDFMergeResult | null = null;
  @State showResultDialog: boolean = false;

  private context: common.UIAbilityContext = getContext(this) as common.UIAbilityContext;
  private pdfMerger: PDFMerger = new PDFMerger();

  build() {
    Column() {
      this.HeaderComponent()

      this.AddFileButton()

      this.FileListComponent()

      this.OutputNameInput()

      this.MergeButton()

      this.ResultDialog()
    }
    .width('100%')
    .height('100%')
    .backgroundColor($r('app.color.background_color'))
    .padding({ left: 16, right: 16, top: 16, bottom: 16 })
  }

  @Builder
  HeaderComponent() {
    Row() {
      Text('PDF合并工具')
        .fontSize(24)
        .fontWeight(FontWeight.Bold)
        .fontColor($r('app.color.text_color'))
    }
    .width('100%')
    .justifyContent(FlexAlign.Center)
    .margin({ bottom: 24 })
  }

  @Builder
  AddFileButton() {
    Column() {
      Button() {
        Row() {
          Image($r('app.media.ic_add'))
            .width(24)
            .height(24)
            .fillColor(Color.White)
            .margin({ right: 8 })

          Text('添加PDF文件')
            .fontSize(16)
            .fontColor(Color.White)
        }
      }
      .width('100%')
      .height(50)
      .backgroundColor($r('app.color.primary_color'))
      .borderRadius(12)
      .onClick(() => {
        this.selectPDFFile();
      })
      .margin({ bottom: 20 })
    }
  }

  @Builder
  FileListComponent() {
    Column() {
      if (this.pdfFiles.length > 0) {
        Row() {
          Text(`文件列表 (${this.pdfFiles.length}个)`)
            .fontSize(16)
            .fontWeight(FontWeight.Medium)
            .fontColor($r('app.color.text_color'))
        }
        .width('100%')
        .margin({ bottom: 12 })

        List() {
          ForEach(this.pdfFiles, (file: PDFFileInfo, index: number) => {
            ListItem() {
              this.FileItemComponent(file, index)
            }
            .margin({ bottom: 8 })
          })
        }
        .width('100%')
        .layoutWeight(1)
      } else {
        Column() {
          Image($r('app.media.ic_folder'))
            .width(80)
            .height(80)
            .fillColor($r('app.color.divider_color'))
            .margin({ bottom: 16 })

          Text('暂无文件，请添加PDF文件')
            .fontSize(14)
            .fontColor($r('app.color.text_secondary'))
        }
        .width('100%')
        .layoutWeight(1)
        .justifyContent(FlexAlign.Center)
      }
    }
    .width('100%')
    .layoutWeight(1)
  }

  @Builder
  FileItemComponent(file: PDFFileInfo, index: number) {
    Row() {
      Image($r('app.media.ic_pdf'))
        .width(40)
        .height(40)
        .fillColor($r('app.color.error_color'))
        .margin({ right: 12 })

      Column() {
        Text(file.name)
          .fontSize(14)
          .fontColor($r('app.color.text_color'))
          .maxLines(1)
          .textOverflow({ overflow: TextOverflow.Ellipsis })
          .width('100%')

        Text(this.pdfMerger.formatFileSize(file.size))
          .fontSize(12)
          .fontColor($r('app.color.text_secondary'))
          .margin({ top: 4 })
      }
      .layoutWeight(1)
      .alignItems(HorizontalAlign.Start)

      Row() {
        if (index > 0) {
          Button('↑')
            .width(36)
            .height(36)
            .backgroundColor($r('app.color.divider_color'))
            .fontColor($r('app.color.text_color'))
            .onClick(() => {
              this.moveUp(index);
            })
            .margin({ right: 8 })
        }

        if (index < this.pdfFiles.length - 1) {
          Button('↓')
            .width(36)
            .height(36)
            .backgroundColor($r('app.color.divider_color'))
            .fontColor($r('app.color.text_color'))
            .onClick(() => {
              this.moveDown(index);
            })
            .margin({ right: 8 })
        }

        Button('删除')
          .width(48)
          .height(36)
          .backgroundColor($r('app.color.error_color'))
          .fontColor(Color.White)
          .onClick(() => {
            this.removeFile(index);
          })
      }
    }
    .width('100%')
    .padding(12)
    .backgroundColor(Color.White)
    .borderRadius(12)
  }

  @Builder
  OutputNameInput() {
    Column() {
      Text('输出文件名')
        .fontSize(14)
        .fontColor($r('app.color.text_secondary'))
        .margin({ bottom: 8 })

      Row() {
        TextInput({ text: this.outputFileName, placeholder: '请输入输出文件名' })
          .fontSize(16)
          .fontColor($r('app.color.text_color'))
          .backgroundColor(Color.White)
          .borderRadius(8)
          .onChange((value: string) => {
            this.outputFileName = value;
          })
          .layoutWeight(1)

        Text('.pdf')
          .fontSize(16)
          .fontColor($r('app.color.text_secondary'))
          .margin({ left: 8 })
      }
      .width('100%')
    }
    .width('100%')
    .margin({ top: 16, bottom: 16 })
  }

  @Builder
  MergeButton() {
    Column() {
      Button() {
        if (this.isMerging) {
          Row() {
            LoadingProgress()
              .width(24)
              .height(24)
              .color(Color.White)
              .margin({ right: 12 })

            Text('合并中...')
              .fontSize(18)
              .fontColor(Color.White)
          }
        } else {
          Row() {
            Image($r('app.media.ic_merge'))
              .width(24)
              .height(24)
              .fillColor(Color.White)
              .margin({ right: 8 })

            Text('合并PDF')
              .fontSize(18)
              .fontColor(Color.White)
          }
        }
      }
      .width('100%')
      .height(56)
      .backgroundColor(this.pdfFiles.length >= 2 ? $r('app.color.primary_color') : $r('app.color.divider_color'))
      .borderRadius(16)
      .enabled(this.pdfFiles.length >= 2 && !this.isMerging)
      .onClick(() => {
        this.mergePDFs();
      })
      .margin({ top: 16 })
    }
    .width('100%')
  }

  @Builder
  ResultDialog() {
    if (this.showResultDialog && this.mergeResult) {
      AlertDialog.show({
        title: this.mergeResult.success ? '合并成功' : '合并失败',
        message: this.mergeResult.message,
        primaryButton: {
          value: this.mergeResult.success ? '分享' : '确定',
          action: () => {
            if (this.mergeResult && this.mergeResult.success) {
              this.shareResult();
            }
          }
        },
        secondaryButton: {
          value: '确定',
          action: () => {
            this.showResultDialog = false;
          }
        },
        alignment: DialogAlignment.Center
      })
    }
  }

  private async selectPDFFile(): Promise<void> {
    try {
      const fileInfo = await this.pdfMerger.selectPDFFile(this.context);
      if (fileInfo) {
        const exists = this.pdfFiles.some(f => f.uri === fileInfo.uri);
        if (exists) {
          this.showToast('该文件已添加');
        } else {
          this.pdfFiles.push(fileInfo);
          this.showToast(`已添加: ${fileInfo.name}`);
        }
      }
    } catch (err) {
      console.error(`选择文件失败: ${JSON.stringify(err)}`);
      this.showToast('选择文件失败');
    }
  }

  private async mergePDFs(): Promise<void> {
    if (this.pdfFiles.length < 2) {
      this.showToast('请至少选择两个PDF文件');
      return;
    }

    if (!this.outputFileName || this.outputFileName.trim() === '') {
      this.showToast('请输入输出文件名');
      return;
    }

    this.isMerging = true;

    try {
      const result = await this.pdfMerger.mergePDFs(
        this.context,
        this.pdfFiles,
        this.outputFileName.trim()
      );

      this.mergeResult = result;
      this.showResultDialog = true;
      this.isMerging = false;

      if (result.success) {
        this.showToast('合并成功');
      } else {
        this.showToast(result.message);
      }
    } catch (err) {
      console.error(`合并失败: ${JSON.stringify(err)}`);
      this.isMerging = false;
      this.showToast('合并失败，请重试');
    }
  }

  private async shareResult(): Promise<void> {
    if (this.mergeResult && this.mergeResult.success) {
      try {
        await this.pdfMerger.sharePDF(
          this.context,
          this.mergeResult.outputUri,
          `${this.outputFileName.trim()}.pdf`
        );
        this.showToast('保存成功');
      } catch (err) {
        console.error(`分享失败: ${JSON.stringify(err)}`);
        this.showToast('保存失败');
      }
    }
    this.showResultDialog = false;
  }

  private removeFile(index: number): void {
    if (index >= 0 && index < this.pdfFiles.length) {
      this.pdfFiles.splice(index, 1);
    }
  }

  private moveUp(index: number): void {
    if (index > 0) {
      const temp = this.pdfFiles[index];
      this.pdfFiles[index] = this.pdfFiles[index - 1];
      this.pdfFiles[index - 1] = temp;
    }
  }

  private moveDown(index: number): void {
    if (index < this.pdfFiles.length - 1) {
      const temp = this.pdfFiles[index];
      this.pdfFiles[index] = this.pdfFiles[index + 1];
      this.pdfFiles[index + 1] = temp;
    }
  }

  private showToast(message: string): void {
    promptAction.showToast({
      message: message,
      duration: 2000
    });
  }
}
