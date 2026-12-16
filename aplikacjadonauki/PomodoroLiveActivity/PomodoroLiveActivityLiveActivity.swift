//
//  PomodoroLiveActivityLiveActivity.swift
//  PomodoroLiveActivity
//
//  Created by Jarek Żurawski on 16/12/2026.
//

import ActivityKit
import WidgetKit
import SwiftUI

struct PomodoroLiveActivityAttributes: ActivityAttributes {
    public struct ContentState: Codable, Hashable {
        // Dynamic stateful properties about your activity go here!
        var emoji: String
    }

    // Fixed non-changing properties about your activity go here!
    var name: String
}

struct PomodoroLiveActivityLiveActivity: Widget {
    var body: some WidgetConfiguration {
        ActivityConfiguration(for: PomodoroLiveActivityAttributes.self) { context in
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

extension PomodoroLiveActivityAttributes {
    fileprivate static var preview: PomodoroLiveActivityAttributes {
        PomodoroLiveActivityAttributes(name: "World")
    }
}

extension PomodoroLiveActivityAttributes.ContentState {
    fileprivate static var smiley: PomodoroLiveActivityAttributes.ContentState {
        PomodoroLiveActivityAttributes.ContentState(emoji: "😀")
     }
     
     fileprivate static var starEyes: PomodoroLiveActivityAttributes.ContentState {
         PomodoroLiveActivityAttributes.ContentState(emoji: "🤩")
     }
}

#Preview("Notification", as: .content, using: PomodoroLiveActivityAttributes.preview) {
   PomodoroLiveActivityLiveActivity()
} contentStates: {
    PomodoroLiveActivityAttributes.ContentState.smiley
    PomodoroLiveActivityAttributes.ContentState.starEyes
}
