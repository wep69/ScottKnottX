## Resolve a nested-comparison level selector ('fl1'/'fl2'): accept a
## level name or a 1-based index into 'lvls', and fail with a clear
## message otherwise (E-02, Fase 6D). Returns the index.
.sk_nest_level <- function(fl, lvls, arg, factor) {
  if (is.null(fl)) return(NULL)
  if (is.character(fl)) {
    if (length(fl) != 1L)
      stop(sprintf("'%s' must be a single level name or index.", arg),
           call. = FALSE)
    idx <- match(fl, lvls)
    if (is.na(idx))
      stop(sprintf("'%s' = \"%s\" is not a level of factor '%s'; levels are: %s.",
                   arg, fl, factor, paste(lvls, collapse = ", ")),
           call. = FALSE)
    return(idx)
  }
  if (!is.numeric(fl) || length(fl) != 1L || is.na(fl) ||
      fl < 1 || fl > length(lvls) || fl != as.integer(fl))
    stop(sprintf("'%s' must be a level name or an index between 1 and %d.",
                 arg, length(lvls)), call. = FALSE)
  as.integer(fl)
}

SK.nest.lm <- function(x,
                       which,
                       fl1,
                       fl2,
                       MSE,
                       dfr,
                       sig.level,
                       round,
                       ...)
{
  my <- as.character(formula(x)[[2]])
  m1 <- gsub('\\:', '\\+', which)
  m2 <- unlist(strsplit(which,
                        '[[:punct:]]'))

  forminter <- as.formula(paste(my, '~', m1))

  aux_r <- aggregate(forminter,
                     data = x$model,
                     function(x) r = length(x))
  reps <- aux_r[[my]]

  aux_mt <- suppressMessages(emmeans::emmeans(x,
                                              specs = m2,
                                              level = 1 - sig.level))

  aux_mt_df <- as.data.frame(aux_mt)

  aux_mt1 <- with(aux_mt_df, emmean)

  aux_mt2 <- data.frame(aux_r[1:length(names(aux_r))-1],
                        means = aux_mt1,
                        reps  = reps)

  aux_mt3 <- aux_mt2[order(aux_mt2[['means']],
                           decreasing = TRUE),]

  nf1 <- unlist(strsplit(which,
                         split = ':'))[1] # nome do primeiro fator do which

  nf2 <- unlist(strsplit(which,
                         split = ':'))[2] # nome do segundo fator do which

  nf3 <- unlist(strsplit(which,
                         split = ':'))[3] # nome do terceiro fator do which

  ## 'fl1'/'fl2' index the levels of 'nf1'/'nf2'; accept level names too
  ## and validate them (E-02, Fase 6D).
  fl1 <- .sk_nest_level(fl1, levels(x$model[, nf1]), "fl1", nf1)
  fl2 <- .sk_nest_level(fl2, levels(x$model[, nf2]), "fl2", nf2)

  if(is.null(fl2)) {
    # Interesse apenas na interacao dupla

    f1 <- levels(x$model[,nf2]) # correspondem aos fatores que se quer comparar!

    f2 <- levels(x$model[,nf1])[fl1] # corresponde ao fator onde se esta fazendo o desdobramento!

    mt <- subset(aux_mt3,
                 eval(parse(text = nf1)) == f2) # pegando as medias de interesse

    row.names(mt) <- paste(mt[,1],
                           mt[,2],
                           sep = '/')
  } else {
    # Interesse na interacao tripla

    f1 <- levels(x$model[,nf3])

    f2 <- levels(x$model[,nf2])[fl2]

    f3 <- levels(x$model[,nf1])[fl1]

    mt <- subset(aux_mt3,
                 eval(parse(text = nf1)) == f3 & eval(parse(text=nf2)) == f2) # pegando as medias de interesse

    row.names(mt) <- paste(mt[,1],
                           mt[,2],
                           mt[,3],
                           sep = '/')
  }
  g <- nrow(mt)

  out_groups <- MaxValue(g,
                         mt,#means and repetitions
                         mMSE      = MSE,#Mean Square Error
                         dfr,
                         sig.level = sig.level,
                         1,
                         rep(0, g),
                         0,
                         rep(0, g))

  out_means_groups <- cbind(format(round(mt[['means']],
                                         round),
                                   nsmall = 2),
                            out_groups[[1]])

  rownames(out_means_groups) <- rownames(mt)
  colnames(out_means_groups) <- c('Means', 'G1')

  #Colancando letrinhas no lugar de numeros
  numericgroup <- as.numeric(out_means_groups[,2])
  group <- numericgroup
  ngroups <- as.numeric(group[length(group)])

  if(ngroups > 26){
    groupletter <- as.vector(t(outer(letters,
                                     letters,
                                     paste,
                                     sep = "")))
  } else {
    groupletter <- letters
  }

  xgroups <- seq(ngroups)

  for(i in 1:ngroups){
    group[group == xgroups[i]] <- groupletter[i]
  }

  newgroups <- matrix("", nrow = length(group), ncol = ngroups)
  aux <- cbind(1:nrow(newgroups), numericgroup)
  newgroups[aux] <- group

  out_means_groups <- data.frame(Means = out_means_groups[,1],
                                 newgroups)
  colnames(out_means_groups) <- c('Means', paste('G', 1:ngroups, sep = ''))

  #Temina aqui!

  out <- list(Result     = out_means_groups,
              Sig.level  = sig.level,
              Replicates = mt[['reps']])

  m.inf <- m.infos.nest.lm(x         = x,
                           my        = my,
                           forminter = forminter,
                           which     = which,
                           fl1       = fl1,
                           fl2       = fl2,
                           sig.level = sig.level,
                           aux_mt    = aux_mt_df)

  res <- list(out  = out,
              info = m.inf,
              stat = out_groups[[2]],
              clus = out_groups[[3]])
}
