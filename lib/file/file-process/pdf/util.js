import { getProjectRoot } from '@/lib/db/base';
import path from 'path';

export async function getFilePageCount(projectId, fileList) {
  const projectRoot = await getProjectRoot();
  let totalPages = 0;

  // 兼容 CommonJS / ESM 导出
  const pdf2mdModule = await import('pdf2md-js');
  const { getPageNum } = pdf2mdModule?.getPageNum ? pdf2mdModule : pdf2mdModule?.default || {};

  if (typeof getPageNum !== 'function') {
    throw new Error('pdf2md-js 模块未正确导出 getPageNum 方法，请检查依赖版本或导出方式');
  }

  for (const file of fileList) {
    if (file.fileName.endsWith('.pdf')) {
      const filePath = path.join(projectRoot, projectId, 'files', file.fileName);
      try {
        const pageCount = await getPageNum(filePath);
        totalPages += pageCount;
        file.pageCount = pageCount;
      } catch (error) {
        console.error(`Failed to get page count for ${file.fileName}:`, error);
      }
    } else {
      totalPages += 1;
      file.pageCount = 1;
    }
  }
  console.log(`Total pages to process: ${totalPages}`);
  return totalPages;
}
