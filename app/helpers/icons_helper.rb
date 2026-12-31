# 絵文字アイコンは仮決定。差し替えるときは、このファイルだけを直す
module IconsHelper
  ICONS = {
    child: "👶",
    breast_milk: "🤱",
    formula: "🍼",
    sleep: "🌙",
    urine: "💧",
    meal: "🥣",
    record: "✏️",
    task: "✅",
    notification: "🔔",
    menu: "≡"
  }.freeze

  # 読み上げソフトに絵文字の名前を読ませないため、aria-hiddenを付ける
  def icon(name, class_name: "icon")
    tag.span(ICONS.fetch(name), class: class_name, aria: { hidden: true })
  end
end
