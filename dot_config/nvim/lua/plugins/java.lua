return {
  {
    "mfussenegger/nvim-jdtls",
    opts = function(_, opts)
      local result = vim.system({ "mise", "where", "java@temurin-25" }, { text = true }):wait()
      if result.code ~= 0 then
        error(
          "JDTLS needs Temurin JDK 25; run mise install from your home directory. "
            .. (result.stderr or "")
        )
      end
      local server_home = vim.trim(result.stdout)
      -- The wrapper's --java-executable overrides the project's JAVA_HOME.
      vim.list_extend(opts.cmd, { "--java-executable", server_home .. "/bin/java" })
      local project = vim.system({ "mise", "where", "java@temurin-21" }, { text = true }):wait()
      if project.code == 0 then
        opts.settings.java.configuration = {
          runtimes = { { name = "JavaSE-21", path = vim.trim(project.stdout), default = true } },
        }
      end
      -- No team formatter is agreed yet; avoid Eclipse-formatting files on save.
      opts.settings.java.format = { enabled = false }
      -- Worktrees commonly share a basename; each needs its own JDTLS state.
      opts.project_name = function(root)
        return root and (vim.fs.basename(root) .. "-" .. vim.fn.sha256(root):sub(1, 12))
      end
    end,
  },
}
