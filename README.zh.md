# 扫描一遍后，只做一次预测

[English](README.md)

一个学习器看到一些按陌生规则定价的订单样例。读过一遍后，它收到一份新订单，还可以自行挑选几份旧订单重新查阅。要准确算出订单变动后的价格，它先前必须记住多少信息？

对于高斯线性定价规则，在高精度要求下，即便允许回查的记录数达到特征维数的某个固定比例，只要该比例小于一，所需内存仍随维数呈平方增长。不过，只需一次精确查询，就能省去高精度保存旧标签的开销。可[阅读论文](paper.pdf)或查看 [LaTeX 源文件](paper.tex)。证明把 [OpenAI 的向量恢复界](PROOFS.md#where-the-imported-mathematical-result-lives)推广到了自适应读取后只需给出一个标量答案的情形。

1.0.1 版采用 JMLR 预印本样式，新增[可复现的 LaTeX 构建流程](BUILD.md)。数学结论、章节与定理编号、实验和 Lean 核验范围均未改变。[最初发布的版本](https://github.com/Myles-AI-Research/query-replay/releases/tag/v1.0.0)保留了早期 PDF 和当时构建 Typst 文稿所用的确切输入文件。这里仍保留 [paper.typ](paper.typ)，方便通过旧链接访问。

## 主要结果

固定 α > 1。共有 n = ⌈αd⌉ 个相互独立的标准高斯行向量，精确标签由单位球面上均匀分布的信号给出。查询由一个隐藏的行向量与尺度为 σ 的独立高斯新息混合而成。只需给出一个标量，让误差不超过 ε 的概率至少为 2/3。初次扫描时，每个读取边界上的状态占 M 比特。扫描结束后，学习器可以自适应地调取 k 条原始记录，临时空间不受限制。

在 (0,1) 中固定 δ，当 d 足够大且 σ/ε 充分大时，最优保留比特数的量级如下。

- 当 1 ≤ k ≤ (1−δ)d 时，为 **d² log₂(σ/ε)**。
- 当 k = 0 时，为 **d² log₂(σ/ε) + d log₂(1/ε)**。

常数可依赖于 α 和 δ。原始记录另行存档。若允许免费精确扫描键、离线预处理，或让外部存储的值包含上下文信息，就改变了问题模型。第 6 节给出不保留任何状态时的精确最优值。第 10 节给出只需 O(d log d) 比特的一种参数范围。当 d−k 很小且允许保留一定内存时，本文仍未得到相互匹配的上下界。

主要用到的外部结果是 [OpenAI 的向量恢复尾界](https://github.com/openai/math/blob/25d68c071b4859f800ddbe07a3d51f37830104d2/preprints/Memory-and-precision-in-noiseless-Gaussian-regression-September-27-2026/build/sections/streaming.tex)。我们结合了条件模拟、标量答案的例外方向界，以及按回查记录集合进行的划分。对于所有尚未发表或未被索引的工作，我们不声称具有优先权。

## 证据与核验

- [证明脉络与假设](PROOFS.md)和 [Lean 输出](lean.log)。已用 Lean 核验部分引理，完整结论的证明见论文。
- [实验设计、预算与局限](EXPERIMENTS.md)。小规模测试涵盖改进量化后出现的结果反转、通过训练得到的读出层、完整求解器和具名字段置换。这些结果未能证明语言模型会加速，也未能证明检索普遍有利。
- 使用 Python 3.13 和标准库即可快速核验。在未经修改的副本中，进入本目录运行以下命令。为便于核对校验和，请保留文件的原始字节，包括换行符。

```sh
python -B verify.py
```

如需核验论文，请安装 Tectonic 0.17.0 并将其加入 PATH，同时安装 [requirements-paper.txt](requirements-paper.txt) 中的 Python 包。以下检查使用临时目录。若本地缺少[指定版本的 JMLR 样式文件](BUILD.md)，脚本会下载并核对其 SHA-256。Tectonic 也可能下载缺少的 TeX 资源。

```sh
python -m pip install -r requirements-paper.txt
python -B verify.py --paper
```

若已备好样式文件和缓存，可运行 `python -B verify.py --paper --cached` 离线核验。如需保留重新构建的副本，请参阅 [BUILD.md](BUILD.md)。

若要完整重跑实验（可选），请使用 NumPy 2.3.2 和 PyTorch 2.8.0（已在 CPU 上测试）。[requirements.txt](requirements.txt) 同时列出了实验与论文的依赖项。两项检查可以使用不同的解释器。

```sh
python -B verify.py --full
```

完整检查会重新运行合成数据脚本和训练，打印有变化的数值输出供复核，并检查各次学习实验的命中率是否在容差范围内。浮点结果和计时会有差异。无需外部检查点、数据集或 GPU。

### Lean

使用 Lean 4.33.1 和已构建的 [mathlib 源码树（切换到测试所用的提交）](https://github.com/leanprover-community/mathlib4/tree/0df444a360eaa60ab8c11dca51a86af692955474)。在该 mathlib 工作区中运行以下命令，将其中的路径替换为本发布版所在的位置。

```sh
python3 -B /path/to/query-replay/check_lean.py lake env lean
```

若 lean 已在 PATH 中且 LEAN_PATH 与之匹配，可在本目录运行 `python -B check_lean.py`。脚本通过标准输入把每个文件分别交给 Lean 从头检查，并核对打印出的公理列表。这项部分核验无需 OpenAI 的上游库。

## 署名与使用条款

建议引用 *One Prediction After a Single Pass. Memory Limits with Adaptive Access to Raw Examples*，Query-Replay，[1.0.1 版](https://github.com/Myles-AI-Research/query-replay/releases/tag/v1.0.1)，2026 年，[论文](paper.pdf)。OpenAI Codex 协助完成了数学研究、软件开发和写作。本研究札记未经外部同行评审。

- 原创 Python 和 Lean 文件以及可运行的命令片段采用 [MIT 许可证](LICENSE)。复制全部或实质性部分时，请保留声明和许可证。
- 原创论文、LaTeX 及早期 Typst 稿件内容、图、文档和合成实验结果的原创呈现方式采用 [CC BY 4.0](https://creativecommons.org/licenses/by/4.0/)。请注明标题与版本，附上来源和许可证链接，保留声明并标明改动。原始事实、哈希值和诊断信息供核验使用，我们不主张独占权利。
- AI4Math 初始模板及构建辅助工具适用[单独的 MIT 声明](STYLE-LICENSE)。未经修改的第三方 JMLR 样式文件需另行获取，适用其自身的声明。图中标签使用嵌入的字体子集，字体来自 ReportLab。详见[字体条款](FONT-LICENSE)。
- 第三方数学成果、引文、链接资源、字体和库组件仍适用各自原有的条款。本项目未打包外部库源码、出版物、数据集或第三方模型权重。随附参数来自合成数据训练。代码许可证不适用于论文。
