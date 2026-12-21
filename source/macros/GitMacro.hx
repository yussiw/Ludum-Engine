package macros;

import haxe.macro.Expr;

class GitMacro
{
	// roda na hora d compilar e grava o hash curto do ultimo commit no jogo
	public static macro function commitHash():ExprOf<String>
	{
		var hash:String = 'desconhecido';
		try
		{
			var git = new sys.io.Process('git', ['rev-parse', '--short', 'HEAD']);
			var output:String = git.stdout.readAll().toString();
			if (git.exitCode() == 0)
				hash = StringTools.trim(output);
			git.close();
		}
		catch (e:Dynamic) {}
		return macro $v{hash};
	}
}
