import { getProjectRoot } from '@/lib/db/base';
import { getTaskConfig } from '@/lib/db/projects';
import convertPrompt from '@/lib/llm/prompts/pdfToMarkdown';
import convertPromptEn from '@/lib/llm/prompts/pdfToMarkdownEn';
import reTitlePrompt from '@/lib/llm/prompts/optimalTitle';
import reTitlePromptEn from '@/lib/llm/prompts/optimalTitleEn';
import path from 'path';

export async function visionProcessing(projectId, fileName, options = {}) {
  try {
    const { updateTask, task, message } = options;

    let taskCompletedCount = task.completedCount;

    console.log('executing vision conversion strategy......');

    // 获取项目路径
    const projectRoot = await getProjectRoot();
    const projectPath = path.join(projectRoot, projectId);
    const filePath = path.join(projectPath, 'files', fileName);

    // 获取项目配置
    const taskConfig = await getTaskConfig(projectId);

    const model = task.visionModel;

    if (!model) {
      throw new Error('please check if pdf conversion vision model is configured');
    }

    if (model.type !== 'vision') {
      throw new Error(
        `${model.modelName}(${model.providerName}) this model is not a vision model, please check [model configuration]`
      );
    }

    if (!model.apiKey) {
      throw new Error(
        `${model.modelName}(${model.providerName}) this model has no api key configured, please check [model configuration]`
      );
    }

    const convert = task.language === 'en' ? convertPromptEn : convertPrompt;
    const reTitle = task.language === 'en' ? reTitlePromptEn : reTitlePrompt;

    //创建临时文件夹分割不同任务产生的临时图片文件，防止同时读写一个文件夹，导致内容出错
    const config = {
      pdfPath: filePath,
      outputDir: path.join(projectPath, 'files'),
      apiKey: model.apiKey,
      model: model.modelId,
      baseUrl: model.endpoint,
      useFullPage: true,
      verbose: false,
      concurrency: taskConfig.visionConcurrencyLimit,
      prompt: convert(),
      textPrompt: reTitle(),
      onProgress: async ({ current, total, taskStatus }) => {
        if (updateTask && task.id) {
          message.current.processedPage = current;
          message.setpInfo = `processing ${fileName} ${current}/${total} pages progress: ${(current / total) * 100}% `;
          await updateTask(task.id, {
            completedCount: taskCompletedCount + current,
            detail: JSON.stringify(message)
          });
        }
      }
    };

    console.log('vision strategy: starting pdf file processing');

    // 兼容 CommonJS 和 ESM 的导出形式，防止在不同打包/运行环境下出现解析失败
    const pdf2mdModule = await import('pdf2md-js');
    const { parsePdf } = pdf2mdModule?.parsePdf ? pdf2mdModule : pdf2mdModule?.default || {};

    if (typeof parsePdf !== 'function') {
      throw new Error('pdf2md-js 模块未正确导出 parsePdf 方法，请检查依赖版本或导出方式');
    }

    try {
      await parsePdf(filePath, config);
    } catch (pdfError) {
      console.error('pdf2md-js parsing error:', pdfError);
      
      // 如果是 Assertion failed 错误，提供更友好的错误信息
      if (pdfError.message && pdfError.message.includes('Assertion failed')) {
        throw new Error(`PDF文件解析失败：文件可能包含不支持的格式或已损坏。请尝试使用其他PDF处理策略，或检查PDF文件是否完整。原始错误：${pdfError.message}`);
      }
      
      // 其他 pdf2md-js 错误
      throw new Error(`PDF视觉处理失败：${pdfError.message || pdfError}`);
    }

    //转换结束
    return { success: true };
  } catch (error) {
    console.error('vision strategy processing error:', error);
    throw error;
  }
}

export default {
  visionProcessing
};
