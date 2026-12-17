# Amigo Secreto compartilhado

Aplicação web simples para o grupo de 11 participantes. O estado do sorteio fica no Supabase, portanto todos precisam usar o mesmo endereço publicado.

## Arquivos
- `index.html`: interface da aplicação.
- `supabase.sql`: banco e funções que preparam e registram os sorteios.

## Configuração (uma única vez)

1. Crie um projeto gratuito em https://supabase.com/.
2. No painel do projeto, abra **SQL Editor**, crie uma consulta, cole todo o conteúdo de `supabase.sql` e execute.
3. Abra **Project Settings → API** (ou **Data API / API Keys**, conforme a versão do painel) e copie:
   - Project URL
   - `anon` / publishable public key
4. Abra `index.html` em um editor de texto. No final do arquivo, substitua:
   - `COLE_A_URL_DO_SEU_PROJETO` pela Project URL.
   - `COLE_A_CHAVE_ANON_PUBLIC` pela chave pública/anon.
5. Publique `index.html` em um serviço de hospedagem estática, como Netlify ou GitHub Pages. Compartilhe o mesmo link com todos.

## Como funciona
O banco prepara uma distribuição aleatória completa que não permite auto-sorteio nem repetição de destinatários. Quando alguém revela seu resultado, a participação é marcada no banco e o destinatário deixa de aparecer entre os nomes disponíveis. A operação é transacional, evitando que duas pessoas recebam o mesmo destinatário em acessos simultâneos.

O resultado de um participante já sorteado pode ser consultado novamente selecionando sua identidade. A interface mostra o resultado apenas para a identidade escolhida.

## Limitação importante sobre identidade
Nesta versão, a identificação é feita por seleção de nome, sem senha ou autenticação individual. Isso atende ao fluxo simples solicitado, mas não impede tecnicamente que alguém escolha o nome de outra pessoa. Para impedir isso, é necessário adicionar uma senha/PIN individual ou login para cada participante.

## Reiniciar o sorteio
Não execute novamente `supabase.sql` para reiniciar. Para um novo sorteio, no SQL Editor execute:

```sql
truncate table private.assignments;
update private.draw_state set initialized = false where id = true;
```

O próximo acesso preparará uma nova distribuição. Isso apaga os resultados anteriores.
