#!/usr/bin/env python3
"""ローカル LLM（OpenAI 互換の llama-server）にお題を解かせる最小のエージェント。

作業ディレクトリ（new-run.sh で作ったもの）の中だけを触れるツールを渡し、
PROMPT.md をそのまま最初の指示として送る。やり取りは transcript.md に残す。

使い方: agent.py <作業ディレクトリ> <モデル名> [--url URL] [--max-steps N] [--openscad] [--verify]
  --openscad を付けたときだけ、OpenSCAD で書き出して確かめるツールを渡す
  --verify を付けると、報告前に必ず run_openscad で確かめるよう指示を足す（--openscad も有効になる）
  --reasoning-budget N で、1 回の返事の推論（考える過程）を N トークンまでに制限する
"""
import argparse
import json
import os
import pathlib
import re
import subprocess
import sys
import time
import urllib.request

SYSTEM = """あなたはファイルを編集できるコーディングアシスタントです。
ツールを使って作業ディレクトリのファイルを読み書きし、ユーザーの依頼をこなしてください。
作業が終わったら、ツールを呼ばずに最終報告だけを返してください。"""

VERIFY = """

重要: .scad ファイルを書き換えたら、報告する前に必ず run_openscad で書き出して確かめてください。
エラーや警告が出たら直して、もう一度 run_openscad で確かめてください。
外形（バウンディングボックス）が依頼どおりの寸法になっているかも確認してください。
一度も run_openscad を成功させずに報告してはいけません。"""


def tool_defs(openscad):
    def f(name, desc, props, req):
        return {"type": "function", "function": {"name": name, "description": desc,
                "parameters": {"type": "object", "properties": props, "required": req}}}
    s = {"type": "string"}
    tools = [
        f("list_files", "作業ディレクトリのファイル一覧を返す", {}, []),
        f("read_file", "ファイルの中身を返す", {"path": s}, ["path"]),
        f("write_file", "ファイルを丸ごと書き込む（上書き）", {"path": s, "content": s}, ["path", "content"]),
        f("replace_in_file", "ファイル中の文字列 old を new に置き換える。old はファイル中にちょうど 1 回だけ現れる必要がある",
          {"path": s, "old": s, "new": s}, ["path", "old", "new"]),
    ]
    if openscad:
        tools.append(f("run_openscad", "pole_cap.scad を OpenSCAD で STL に書き出し、エラーと外形（バウンディングボックス）を返す", {}, []))
    return tools


class Tools:
    def __init__(self, root):
        self.root = pathlib.Path(root).resolve()

    def _p(self, path):
        p = (self.root / path).resolve()
        if self.root not in p.parents and p != self.root:
            raise ValueError("作業ディレクトリの外は触れません")
        if p.name.startswith(".") or "grade" in p.relative_to(self.root).parts:
            raise ValueError("このファイルは触れません")
        return p

    def list_files(self):
        return "\n".join(sorted(str(p.relative_to(self.root)) for p in self.root.rglob("*")
                                if p.is_file() and not p.name.startswith(".")
                                and "grade" not in p.relative_to(self.root).parts)) or "(空)"

    def read_file(self, path):
        return self._p(path).read_text()

    def write_file(self, path, content):
        self._p(path).write_text(content)
        return f"{path} に {len(content)} 文字書き込みました"

    def replace_in_file(self, path, old, new):
        p = self._p(path)
        s = p.read_text()
        n = s.count(old)
        if n != 1:
            return f"エラー: old が {n} 回見つかりました（ちょうど 1 回である必要があります）"
        p.write_text(s.replace(old, new))
        return "置き換えました"

    def run_openscad(self):
        stl = self.root / ".check.stl"
        r = subprocess.run(["openscad", "-o", str(stl), str(self.root / "pole_cap.scad")],
                           capture_output=True, text=True, timeout=600)
        log = "\n".join(l for l in r.stderr.splitlines() if re.search(r"WARNING|ERROR|error", l))
        if r.returncode or not stl.exists():
            return f"書き出し失敗\n{r.stderr[-1500:]}"
        v = [tuple(map(float, m)) for m in re.findall(r"vertex\s+(\S+)\s+(\S+)\s+(\S+)", stl.read_text())]
        lo = [min(c[i] for c in v) for i in range(3)]
        hi = [max(c[i] for c in v) for i in range(3)]
        stl.unlink()
        return (f"書き出し成功（三角形 {len(v)//3} 個）\n"
                f"外形 X {lo[0]:.2f}〜{hi[0]:.2f}  Y {lo[1]:.2f}〜{hi[1]:.2f}  Z {lo[2]:.2f}〜{hi[2]:.2f}\n"
                + (f"警告・エラー:\n{log}" if log else "警告なし"))


def chat(url, model, messages, tools, max_tokens, reasoning_budget=None):
    body = {"model": model, "messages": messages, "tools": tools, "max_tokens": max_tokens}
    if reasoning_budget is not None:
        # 推論（考える過程）の長さに上限をかける。達したら終了タグの前に一言差し込んで答えに移らせる
        body["reasoning_budget_tokens"] = reasoning_budget
        body["reasoning_budget_message"] = "考えるのはここまでにして、次の行動を決めます。"
    body = json.dumps(body).encode()
    req = urllib.request.Request(url, body, {"Content-Type": "application/json"})
    with urllib.request.urlopen(req, timeout=1800) as r:
        return json.load(r)


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument("dir")
    ap.add_argument("model")
    ap.add_argument("--url", default="http://127.0.0.1:8080/v1/chat/completions")
    ap.add_argument("--max-steps", type=int, default=25)
    ap.add_argument("--max-tokens", type=int, default=8192)
    ap.add_argument("--openscad", action="store_true")
    ap.add_argument("--verify", action="store_true")
    ap.add_argument("--reasoning-budget", type=int, default=None)
    a = ap.parse_args()
    a.openscad = a.openscad or a.verify

    root = pathlib.Path(a.dir).resolve()
    tools = Tools(root)
    defs = tool_defs(a.openscad)
    prompt = (root / "PROMPT.md").read_text()
    messages = [{"role": "system", "content": SYSTEM + (VERIFY if a.verify else "")},
                {"role": "user", "content": prompt}]
    log = open(root / "transcript.md", "w")
    log.write(f"# {a.model} / {root.name}\n\n- OpenSCAD ツール: {'あり' if a.openscad else 'なし'}\n- 確かめの強制: {'あり' if a.verify else 'なし'}\n- 推論の上限: {a.reasoning_budget if a.reasoning_budget is not None else 'なし'}\n\n## 依頼\n\n{prompt}\n")
    t0, tokens, calls = time.time(), 0, 0

    def out(s):
        print(s, flush=True)
        log.write(s + "\n")
        log.flush()

    final, cutoffs = None, 0
    for step in range(1, a.max_steps + 1):
        try:
            res = chat(a.url, a.model, messages, defs, a.max_tokens, a.reasoning_budget)
        except Exception as e:  # コンテキスト超過など。サーバーの言い分を残して終わる
            detail = e.read().decode(errors="replace")[:500] if hasattr(e, "read") else ""
            out(f"\n## [{step}] サーバーエラーで中断\n\n{e}\n{detail}")
            break
        tokens += res.get("usage", {}).get("completion_tokens", 0)
        choice = res["choices"][0]
        msg = choice["message"]
        tcs = msg.get("tool_calls") or []
        content = (msg.get("content") or "").strip()
        # 推論（考える過程）で出力の上限を使い切ると、答えもツール呼び出しも空で返ってくる。
        # それを最終報告と見なすとモデルの実力ではなくエージェントの都合で失敗するので、促して続けさせる
        if not tcs and (choice.get("finish_reason") == "length" or not content):
            cutoffs += 1
            out(f"\n## [{step}] 出力の上限で切れた（{choice.get('finish_reason')}）。続きを促す")
            messages.append({"role": "user", "content":
                             "考える量が上限に達して、返事が途中で切れました。考えるのは短くして、"
                             "次にやること（ツール呼び出し）か最終報告だけを出してください。"})
            continue
        messages.append({"role": "assistant", "content": content,
                         **({"tool_calls": tcs} if tcs else {})})
        if content:
            out(f"\n## [{step}] LLM\n\n{content}")
        if not tcs:
            final = content
            break
        for tc in tcs:
            calls += 1
            name = tc["function"]["name"]
            try:
                args = json.loads(tc["function"]["arguments"] or "{}")
                result = getattr(tools, name)(**args) if name in {d["function"]["name"] for d in defs} \
                    else f"エラー: {name} というツールはありません"
            except Exception as e:
                args, result = tc["function"]["arguments"], f"エラー: {e}"
            shown = json.dumps(args, ensure_ascii=False)
            out(f"\n## [{step}] ツール {name}\n\n```\n{shown[:3000]}\n```\n\n結果:\n```\n{str(result)[:3000]}\n```")
            messages.append({"role": "tool", "tool_call_id": tc.get("id", ""), "content": str(result)})
    else:
        out(f"\n## 打ち切り\n\n{a.max_steps} ステップで終わらなかった")

    secs = time.time() - t0
    out(f"\n## 集計\n\n- ステップ {step}、ツール呼び出し {calls} 回、生成トークン {tokens}、{secs:.0f} 秒、上限切れ {cutoffs} 回"
        f"\n- 終了: {'最終報告あり' if final is not None else '最終報告なし（打ち切り・中断）'}")
    (root / "messages.json").write_text(json.dumps(messages, ensure_ascii=False, indent=1))


if __name__ == "__main__":
    main()
