# apollo-api-launcher

O build clona sempre a HEAD de develop; publicar neste repositório dispara um novo build no Render para o serviço da Academia da Mulher.

Repositório **público de build** para a API privada `apollofitweb/apollo-web`.

Não contém código-fonte. O `Dockerfile` clona o repositório privado durante o
build no Render usando o Secret File `github_token.txt`, que nunca é
commitado aqui. Usado pelo serviço Render `srv-apollofit-api-academidamulher-mxnuph9p`.
