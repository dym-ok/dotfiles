-- CodeCompanion setup
--
return {
  {
    "MeanderingProgrammer/render-markdown.nvim",
    ft = { "markdown", "codecompanion" },
  },
  {
    "HakonHarnes/img-clip.nvim",
    opts = {
      filetypes = {
        codecompanion = {
          prompt_for_file_name = false,
          template = "[Image]($FILE_PATH)",
          use_absolute_path = true,
        },
      },
    },
  },
  -- CodeCompletion configuration
  {
    "olimorris/codecompanion.nvim",
    version = "^19.0.0",
    opts = function()
      require("codecompanion").setup({
        adapters = {
          acp = {
            claude_code = function()
              return require("codecompanion.adapters").extend("claude_code", {
                defaults = {
                  mcpServers = "inherit_from_config",
                },
                env = {
                  CLAUDE_CODE_OAUTH_TOKEN = "cmd:op read op://Private/ClaudeCodeKey/credential --no-newline",
                },
              })
            end,
            codex = function()
              return require("codecompanion.adapters").extend("codex", {
                defaults = {
                  auth_method = "openai-api-key", -- "openai-api-key"|"codex-api-key"|"chatgpt"
                },
                env = {
                  OPENAI_API_KEY = "cmd:op read op://Private/Open-AI-key/credential --no-newline",
                },
              })
            end,
            gemini_cli = function()
              return require("codecompanion.adapters").extend("gemini_cli", {
                defaults = {
                  auth_method = "gemini-api-key", -- "oauth-personal"|"gemini-api-key"|"vertex-ai"
                },
                env = {
                  GEMINI_API_KEY = "cmd:op read op://Private/GeminiAPIKey/credential --no-newline",
                },
              })
            end,
          },
        },
        -- extensions = {
        --   mcphub = {
        --     callback = "mcphub.extensions.codecompanion",
        --     opts = {
        --       make_vars = true,
        --       make_slash_commands = true,
        --       show_result_in_chat = true,
        --     },
        --   },
        -- },
        interactions = {
          cli = {
            agent = "claude_code",
            agents = {
              claude_code = {
                cmd = "claude",
                args = {},
                description = "Claude Code CLI",
                provider = "terminal",
              },
              codex = {
                cmd = "codex",
                args = {},
                description = "OpenAI Codex CLI",
              },
            },
          },
        },
      })
    end,
  },
  dependencies = {
    "nvim-lua/plenary.nvim",
    "nvim-treesitter/nvim-treesitter",
    "ravitemer/mcphub.nvim",
  },
}
