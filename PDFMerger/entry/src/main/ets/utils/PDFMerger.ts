import pdfDocument from '@ohos.pdfDocument';
import fs from '@ohos.file.fs';
import common from '@ohos.app.ability.common';
import picker from '@ohos.file.picker';

export interface PDFFileInfo {
  id: number;
  uri: string;
  name: string;
  size: number;
  path: string;
}

export class PDFMergeResult {
  success: boolean = false;
  message: string = '';
  outputUri: string = '';
}

export class PDFMerger {
  private nextId: number = 1;

  async selectPDFFile(context: common.UIAbilityContext): Promise<PDFFileInfo | null> {
    try {
      const documentPicker = new picker.DocumentViewPicker();
      const result = await documentPicker.select({
        maxSelectNumber: 1,
        fileSuffixFilters: ['.pdf']
      });

      if (result && result.length > 0) {
        const uri = result[0];
        const fileInfo = await this.getFileInfo(uri);
        return {
          id: this.nextId++,
          uri: uri,
          name: fileInfo.name,
          size: fileInfo.size,
          path: uri
        };
      }
      return null;
    } catch (err) {
      console.error(`选择PDF文件失败: ${JSON.stringify(err)}`);
      return null;
    }
  }

  private async getFileInfo(uri: string): Promise<{ name: string, size: number }> {
    try {
      const file = fs.openSync(uri, fs.OpenMode.READ_ONLY);
      const stat = fs.statSync(file.fd);
      fs.closeSync(file);

      const name = uri.substring(uri.lastIndexOf('/') + 1);
      return {
        name: name,
        size: stat.size
      };
    } catch (err) {
      console.error(`获取文件信息失败: ${JSON.stringify(err)}`);
      return {
        name: uri.substring(uri.lastIndexOf('/') + 1),
        size: 0
      };
    }
  }

  async mergePDFs(
    context: common.UIAbilityContext,
    pdfFiles: PDFFileInfo[],
    outputFileName: string
  ): Promise<PDFMergeResult> {
    const result: PDFMergeResult = new PDFMergeResult();

    if (pdfFiles.length < 2) {
      result.success = false;
      result.message = '请至少选择两个PDF文件';
      return result;
    }

    try {
      const outputDoc = pdfDocument.createBlank({
        width: 595,
        height: 842
      });

      for (const pdfFile of pdfFiles) {
        try {
          const inputDoc = await this.openPDFDocument(pdfFile.uri);
          if (inputDoc) {
            const pageCount = inputDoc.getPageCount();
            for (let i = 0; i < pageCount; i++) {
              const page = inputDoc.getPage(i);
              const pageInfo = page.getPageInfo();
              
              const newPage = outputDoc.insertPage(outputDoc.getPageCount(), {
                width: pageInfo.size.width,
                height: pageInfo.size.height
              });

              const canvas = newPage.getCanvas();
              canvas.drawPDFPage(page, {
                x: 0,
                y: 0,
                width: pageInfo.size.width,
                height: pageInfo.size.height
              });
            }
          }
        } catch (err) {
          console.error(`处理文件 ${pdfFile.name} 失败: ${JSON.stringify(err)}`);
        }
      }

      const outputPath = await this.savePDF(context, outputDoc, outputFileName);
      if (outputPath) {
        result.success = true;
        result.message = '合并成功';
        result.outputUri = outputPath;
      } else {
        result.success = false;
        result.message = '保存文件失败';
      }

      return result;
    } catch (err) {
      console.error(`合并PDF失败: ${JSON.stringify(err)}`);
      result.success = false;
      result.message = `合并失败: ${err.message || '未知错误'}`;
      return result;
    }
  }

  private async openPDFDocument(uri: string): Promise<pdfDocument.PdfDocument | null> {
    try {
      const file = fs.openSync(uri, fs.OpenMode.READ_ONLY);
      const stat = fs.statSync(file.fd);
      const buffer = new ArrayBuffer(stat.size);
      fs.readSync(file.fd, buffer);
      fs.closeSync(file);

      const doc = pdfDocument.loadFromData(buffer, {});
      return doc;
    } catch (err) {
      console.error(`打开PDF文件失败: ${JSON.stringify(err)}`);
      return null;
    }
  }

  private async savePDF(
    context: common.UIAbilityContext,
    doc: pdfDocument.PdfDocument,
    fileName: string
  ): Promise<string | null> {
    try {
      const documentsDir = context.filesDir;
      const outputPath = `${documentsDir}/${fileName}.pdf`;

      const data = doc.saveToData();
      const file = fs.openSync(outputPath, fs.OpenMode.CREATE | fs.OpenMode.READ_WRITE);
      fs.writeSync(file.fd, data);
      fs.closeSync(file);

      return outputPath;
    } catch (err) {
      console.error(`保存PDF失败: ${JSON.stringify(err)}`);
      return null;
    }
  }

  async sharePDF(context: common.UIAbilityContext, filePath: string, fileName: string): Promise<void> {
    try {
      const documentPicker = new picker.DocumentViewPicker();
      const result = await documentPicker.save({
        newFileNames: [fileName]
      });

      if (result && result.length > 0) {
        const destUri = result[0];
        const sourceFile = fs.openSync(filePath, fs.OpenMode.READ_ONLY);
        const destFile = fs.openSync(destUri, fs.OpenMode.CREATE | fs.OpenMode.READ_WRITE);
        
        const stat = fs.statSync(sourceFile.fd);
        const buffer = new ArrayBuffer(stat.size);
        fs.readSync(sourceFile.fd, buffer);
        fs.writeSync(destFile.fd, buffer);
        
        fs.closeSync(sourceFile);
        fs.closeSync(destFile);
      }
    } catch (err) {
      console.error(`分享PDF失败: ${JSON.stringify(err)}`);
    }
  }

  formatFileSize(bytes: number): string {
    if (bytes === 0) return '0 B';
    const k = 1024;
    const sizes = ['B', 'KB', 'MB', 'GB'];
    const i = Math.floor(Math.log(bytes) / Math.log(k));
    return parseFloat((bytes / Math.pow(k, i)).toFixed(2)) + ' ' + sizes[i];
  }
}
