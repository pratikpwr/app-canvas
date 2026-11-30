import 'dart:convert';

/// A complete To-Do mini app in the format of the `create_app` agent tool.
///
/// Canvas uses this JSON for two jobs:
/// 1. It seeds the first mini app on the first launch.
/// 2. It is the reference example in the agent system prompt.
///
/// Keep the JSON valid for Stac 2.0.0-dev.1 and for `SpecValidator`.
const String sampleTodoAppJson = r'''
{
  "name": "To-Do",
  "description": "Tasks with a done state.",
  "icon": "task_alt",
  "color": "#4F46E5",
  "collections": [
    {
      "name": "tasks",
      "description": "Things to do.",
      "fields": [
        {"name": "title", "type": "text", "required": true},
        {"name": "done", "type": "boolean", "default": false}
      ]
    }
  ],
  "derived": {
    "openCount": "length(filter(tasks, item.done != true))",
    "doneCount": "length(filter(tasks, item.done == true))"
  },
  "screen": {
    "type": "scaffold",
    "body": {
      "type": "column",
      "crossAxisAlignment": "stretch",
      "children": [
        {
          "type": "padding",
          "padding": {"left": 16, "right": 16, "top": 12, "bottom": 8},
          "child": {
            "type": "form",
            "child": {
              "type": "row",
              "children": [
                {
                  "type": "expanded",
                  "child": {
                    "type": "textFormField",
                    "id": "title",
                    "textCapitalization": "sentences",
                    "decoration": {"hintText": "Add a task", "filled": true},
                    "validatorRules": [
                      {"rule": "isLength", "options": {"min": 1}, "message": "Type a task"}
                    ]
                  }
                },
                {"type": "sizedBox", "width": 8},
                {
                  "type": "iconButton",
                  "tooltip": "Add",
                  "icon": {"type": "icon", "icon": "add"},
                  "onPressed": {
                    "actionType": "validateForm",
                    "isValid": {
                      "actionType": "canvasInsert",
                      "collection": "tasks",
                      "values": {"title": "{{form.title}}", "done": false},
                      "resetForm": true
                    }
                  }
                }
              ]
            }
          }
        },
        {
          "type": "padding",
          "padding": {"left": 20, "right": 8},
          "child": {
            "type": "row",
            "children": [
              {
                "type": "expanded",
                "child": {
                  "type": "observer",
                  "child": {
                    "type": "text",
                    "data": "{{openCount}} open, {{doneCount}} done",
                    "style": {"type": "theme", "textTheme": "labelLarge", "color": "onSurfaceVariant"}
                  }
                }
              },
              {
                "type": "textButton",
                "child": {"type": "text", "data": "Clear done"},
                "onPressed": {
                  "actionType": "canvasDelete",
                  "collection": "tasks",
                  "where": [{"field": "done", "op": "eq", "value": true}]
                }
              }
            ]
          }
        },
        {
          "type": "expanded",
          "child": {
            "type": "listView",
            "padding": {"left": 8, "right": 8, "bottom": 24},
            "items": "{{tasks}}",
            "itemTemplate": {
              "type": "listTile",
              "leading": {
                "type": "conditional",
                "condition": "{{done}} == true",
                "ifTrue": {
                  "type": "iconButton",
                  "icon": {"type": "icon", "icon": "check_circle", "color": "primary"},
                  "onPressed": {"actionType": "canvasToggle", "collection": "tasks", "id": "{{id}}", "field": "done"}
                },
                "ifFalse": {
                  "type": "iconButton",
                  "icon": {"type": "icon", "icon": "radio_button_unchecked"},
                  "onPressed": {"actionType": "canvasToggle", "collection": "tasks", "id": "{{id}}", "field": "done"}
                }
              },
              "title": {"type": "text", "data": "{{title}}"},
              "trailing": {
                "type": "iconButton",
                "tooltip": "Delete",
                "icon": {"type": "icon", "icon": "delete_outline"},
                "onPressed": {"actionType": "canvasDelete", "collection": "tasks", "id": "{{id}}"}
              }
            },
            "emptyTemplate": {
              "type": "padding",
              "padding": 32,
              "child": {
                "type": "text",
                "data": "No tasks yet. Add one above.",
                "textAlign": "center",
                "style": {"color": "onSurfaceVariant"}
              }
            }
          }
        }
      ]
    }
  }
}
''';

/// [sampleTodoAppJson] as a map.
Map<String, dynamic> get sampleTodoApp =>
    jsonDecode(sampleTodoAppJson) as Map<String, dynamic>;
