import { CommentSticker } from './Models';

export interface CommentPart { offset: number; text: string; url: string; }

// 与上游相同，仅将目录中已知的括号标记替换为行内表情，未知标记保留原文。
export function commentParts(text: string, emojis: CommentSticker[]): CommentPart[] {
  const parts: CommentPart[] = [];
  const pattern = /\(([^)]+)\)/g;
  let offset = 0;
  let match = pattern.exec(text);
  while (match) {
    const slug = match[1];
    const emoji = emojis.find((value: CommentSticker) => value.slug === slug);
    if (emoji && emoji.url.startsWith('https://s.pximg.net/')) {
      if (match.index > offset) parts.push({ offset: offset, text: text.substring(offset, match.index), url: '' });
      parts.push({ offset: match.index, text: match[0], url: emoji.url }); offset = match.index + match[0].length;
    }
    match = pattern.exec(text);
  }
  if (offset < text.length) parts.push({ offset: offset, text: text.substring(offset), url: '' });
  return parts;
}
