import UIKit

final class PlacementSettings:UIViewController {
    weak var game:Game?

    override func viewDidLoad(){
        super.viewDidLoad()
        guard let game else{return}
        let ink=UIColor(hex:0x42284e)
        view.backgroundColor=UIColor(hex:0xfff7e5)
        view.tintColor=UIColor(hex:0x116d75)
        let scroll=UIScrollView()
        let stack=UIStackView()
        stack.axis = .vertical
        stack.spacing=14
        for item in [scroll,stack] {item.translatesAutoresizingMaskIntoConstraints=false}
        view.addSubview(scroll);scroll.addSubview(stack)
        let safe=view.safeAreaLayoutGuide, content=scroll.contentLayoutGuide
        NSLayoutConstraint.activate([
            scroll.leadingAnchor.constraint(equalTo:safe.leadingAnchor),
            scroll.trailingAnchor.constraint(equalTo:safe.trailingAnchor),
            scroll.topAnchor.constraint(equalTo:safe.topAnchor),
            scroll.bottomAnchor.constraint(equalTo:safe.bottomAnchor),
            stack.leadingAnchor.constraint(equalTo:content.leadingAnchor,constant:24),
            stack.trailingAnchor.constraint(equalTo:content.trailingAnchor,constant:-24),
            stack.widthAnchor.constraint(equalTo:scroll.frameLayoutGuide.widthAnchor,constant:-48),
            stack.topAnchor.constraint(equalTo:content.topAnchor,constant:28),
            stack.bottomAnchor.constraint(equalTo:content.bottomAnchor,constant:-24)
        ])
        func caption(_ text:String,_ style:UIFont.TextStyle)->UILabel {
            let label=UILabel()
            label.text=text;label.font = .preferredFont(forTextStyle:style)
            label.adjustsFontForContentSizeCategory=true
            label.textColor=ink;label.numberOfLines=0
            return label
        }
        let title=caption("Settings",.title2)
        title.accessibilityTraits = .header
        let done=UIButton(type:.system)
        done.setTitle("Done",for:.normal)
        done.addAction(UIAction{[weak self] _ in self?.dismiss(animated:true)},for:.touchUpInside)
        done.heightAnchor.constraint(greaterThanOrEqualToConstant:44).isActive=true
        let header=UIStackView(arrangedSubviews:[title,done])
        header.spacing=12
        stack.addArrangedSubview(header)
        let generous=UISwitch()
        generous.onTintColor=view.tintColor
        generous.isOn=game.book.generousSnap == true
        generous.accessibilityLabel="Generous Snap"
        generous.addAction(UIAction{[weak game,weak generous] _ in
            game?.book.generousSnap=generous?.isOn
            game?.book.save()
        },for:.valueChanged)
        let row=UIStackView(arrangedSubviews:[caption("Generous Snap",.headline),generous])
        row.alignment = .center;row.spacing=12
        stack.addArrangedSubview(row)
        stack.addArrangedSubview(caption("Allow drops up to 45% of the sticker width from its spot. Stickers settle when you let go.",.subheadline))
        func option(_ name:String,_ detail:String,_ enabled:Bool,_ change:@escaping (inout Scrapbook,Bool)->Void){
            let control=UISwitch()
            control.isOn=enabled;control.onTintColor=view.tintColor
            control.accessibilityLabel=name
            control.addAction(UIAction{[weak game,weak control] _ in
                guard let game,let control else{return}
                change(&game.book,control.isOn)
                game.book.save();game.foley.play(.tick)
            },for:.valueChanged)
            let row=UIStackView(arrangedSubviews:[caption(name,.headline),control])
            row.alignment = .center;row.spacing=12
            stack.addArrangedSubview(row)
            stack.addArrangedSubview(caption(detail,.subheadline))
        }
        option("Tap for a clue","Tap an empty space to highlight its sticker in the tray.",game.book.helped){$0.helped=$1}
        option("Left-handed tray","Put the tray on the left in landscape.",game.book.mirror){$0.mirror=$1}
    }
}
