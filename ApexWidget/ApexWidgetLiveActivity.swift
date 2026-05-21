//
//  ApexWidgetLiveActivity.swift
//  ApexWidget
//
//  Created by Tuan Le on 21/5/26.
//

import ActivityKit
import WidgetKit
import SwiftUI

struct ApexWidgetAttributes: ActivityAttributes {
    public struct ContentState: Codable, Hashable {
        // Dynamic stateful properties about your activity go here!
        var emoji: String
    }

    // Fixed non-changing properties about your activity go here!
    var name: String
}

struct ApexWidgetLiveActivity: Widget {
    var body: some WidgetConfiguration {
        ActivityConfiguration(for: ApexWidgetAttributes.self) { context in
            // Lock screen/banner UI goes here
            VStack {
                Text("Hello \(context.state.emoji)")
            }
            .activityBackgroundTint(Color.cyan)
            .activitySystemActionForegroundColor(Color.black)

        } dynamicIsland: { context in
            DynamicIsland {
                // Expanded UI goes here.  Compose the expanded UI through
                // various regions, like leading/trailing/center/bottom
                DynamicIslandExpandedRegion(.leading) {
                    Text("Leading")
                }
                DynamicIslandExpandedRegion(.trailing) {
                    Text("Trailing")
                }
                DynamicIslandExpandedRegion(.bottom) {
                    Text("Bottom \(context.state.emoji)")
                    // more content
                }
            } compactLeading: {
                Text("L")
            } compactTrailing: {
                Text("T \(context.state.emoji)")
            } minimal: {
                Text(context.state.emoji)
            }
            .widgetURL(URL(string: "http://www.apple.com"))
            .keylineTint(Color.red)
        }
    }
}

extension ApexWidgetAttributes {
    fileprivate static var preview: ApexWidgetAttributes {
        ApexWidgetAttributes(name: "World")
    }
}

extension ApexWidgetAttributes.ContentState {
    fileprivate static var smiley: ApexWidgetAttributes.ContentState {
        ApexWidgetAttributes.ContentState(emoji: "😀")
     }
     
     fileprivate static var starEyes: ApexWidgetAttributes.ContentState {
         ApexWidgetAttributes.ContentState(emoji: "🤩")
     }
}

#Preview("Notification", as: .content, using: ApexWidgetAttributes.preview) {
   ApexWidgetLiveActivity()
} contentStates: {
    ApexWidgetAttributes.ContentState.smiley
    ApexWidgetAttributes.ContentState.starEyes
}
