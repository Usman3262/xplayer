import ReactMarkdown from "react-markdown";
import remarkGfm from "remark-gfm";

/** Admin Markdown (pages, text sections). Raw HTML is not rendered. */
export function Markdown({ children }: { children: string }) {
  return (
    <div className="prose-site">
      <ReactMarkdown remarkPlugins={[remarkGfm]}>{children}</ReactMarkdown>
    </div>
  );
}
