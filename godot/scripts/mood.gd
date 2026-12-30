## 2026-12-28（「人物の作りを背景の画に追いつかせる」、ユーザー「これでやってみよう」）: on a few lines that carry the scene the face
## changes with what is said (the drawings in assets/faces_style/<k>_<mood>[_talk].png, baked by prep as the three others). The
## face takes the mood as the line starts and keeps it LINGER s after it ends; a blink is still the closed eyes. Only the lines
## below: everywhere else the face is as it was. --mood0: never (check only)
extends RefCounted
const LINGER := 2.0
# who -> mood -> lines (the line's text as it is in godot/story/*.txt)
const LINES := {
	"natsuki": {
		"smile": ["澪、うまいじゃん。もう澪でいこうよ。", "はーい。テイクツー。今度は笑わない。", "みんな、映画の観すぎ。", "はい、カット。手、赤いよ。", "はーい、看護学科。十分で戻る。"],
		"stiff": ["澪。上映会のとき、隣にいてくれる？　それだけでいいから。", "みんなに、話したいことがあるんだけど。", "……澪。", "ん。そっか。あとでね。", "ありがと。あのね。去年の——", "ん。じゃあ、あとで、二人で。", "澪。戻ったら、さっきの話。"],
	},
	"makoto": {
		"care": ["澪さんは。……頭、痛くないですか。", "……澪さん、……手、……痛く、ないですか……"],
		"stiff": ["なんか、ちょっと、ぼーっとします。ろうそく、見すぎですね。", "来ないで。あなたまで倒れる。……誰が、開けるんですか。", "……もう、……息……"],
	},
	"taiga": {
		"stiff": ["噛まれちゃいねえよ。", "でも、まあ。ルール３、だろ。", "俺が危ないなら、閉じ込めとけ。地下なら、閂がかかる。発電機も、見てられるし。", "俺が自分で検査する。朝まで、下に居る。それで何もなければ、大丈夫だろ。", "陽太、……開けてやれよ。"],
	},
	"kiryu": {
		"stiff": ["朝まで、誰も入れるな。", "……俺でもだ。", "陽太の、", "いや。カット。"],
	},
}
static var OFF := "--mood0" in OS.get_cmdline_user_args()
static func _n(x: String) -> String:   # the line as shown is wrapped (newlines, zero-width marks) and, in English, translated
	var o := ""
	for ch in x:
		if ch != "\n" and ch != " " and ch != "　" and ch != "\u200b": o += ch
	return o
static func of(k: String, text: String) -> String:
	if OFF or not LINES.has(k): return ""
	var t := _n(text)
	for m in LINES[k]:
		for l in LINES[k][m]:
			if t == _n(l) or t == _n(String(TranslationServer.translate(l))): return m
	return ""
