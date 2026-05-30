## シンボリックリンク

```sh
ls -1  | grep '^rails' | grep -v '.tsv' | sort | xargs -I{} bash -c 'cd {} && [[ ! -f Makefile ]] && ln -s ../Makefile.shared ./Makefile'
ls -1  | grep '^rails' | grep -v '.tsv' | sort | xargs -I{} bash -c 'cd {} && [[ ! -f compose.yaml ]] && ln -s ../compose.yaml.shared ./compose.yaml'
```

## APIモードでのrails new

```sh
bundle exec rails new . --api --skip-bundle && rm -rf .git
```

## configを出す

```sh
ls -1  | grep '^rails' | grep -v '.tsv' | sort | xargs -I{} bash -c 'cd {} && make config'
```
