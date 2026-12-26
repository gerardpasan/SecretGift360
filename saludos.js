/* Frases del saludo del inicio de SecretGift360 (las usa saludo360.js). */
window.SALUDOS360 = {
  boton: 'btn',
  frases: [
    { cuando: { franja: ['madrugada'] }, e: '🦉', t: '¿Tramando sorpresas a estas horas?', s: 'Nadie se enterará. Palabra.', b: { txt: 'Amigo invisible', href: '#amigos' } },
    { cuando: { franja: ['manana'] }, e: '☀️', t: 'Buen día para organizar un amigo invisible', s: 'En un minuto: apuntas a la gente y cada uno recibe su papelito.', b: { txt: 'Crear sorteo', href: '#amigos' } },
    { cuando: { franja: ['manana'] }, e: '🎁', t: '¿Hay algún cumple a la vista?', s: 'Haz una lista de deseos y que cada uno reserve en secreto lo que regala.', b: { txt: 'Lista de deseos', href: '#listas' } },
    { cuando: { franja: ['mediodia'] }, e: '🥪', t: 'Plan para la sobremesa', s: '¿Una partida de «Roba un regalo»? Risas aseguradas.', b: { txt: 'Roba un regalo', href: '#robo' } },
    { cuando: { franja: ['tarde'] }, e: '🤫', t: 'Tarde de secretos', s: 'Organiza el sorteo y que nadie sepa a quién le toca hasta el gran día.', b: { txt: 'Amigo invisible', href: '#amigos' } },
    { cuando: { franja: ['tarde'] }, e: '🎀', t: 'Los mejores regalos se piensan con tiempo', s: 'Apunta lo que te gustaría y compártelo con los tuyos.', b: { txt: 'Lista de deseos', href: '#listas' } },
    { cuando: { franja: ['noche'] }, e: '🌙', t: '¿Algo entre manos?', s: 'Prepara el sorteo ahora y mañana lo envías al grupo.', b: { txt: 'Crear sorteo', href: '#amigos' } },
    { cuando: { dias: [5, 6], franja: ['tarde', 'noche'] }, e: '🎉', t: '¿Cena con amigos este finde?', s: 'Que cada uno traiga un regalo y jugad a «Roba un regalo».', b: { txt: 'Roba un regalo', href: '#robo' } },
    { cuando: { desde: '11-15', hasta: '12-23' }, e: '🎄', t: 'Faltan {n} {dias} para Navidad', s: 'Ya es hora de montar el amigo invisible de la familia o del trabajo.', cuenta: '12-25', b: { txt: 'Crear sorteo', href: '#amigos' } },
    { cuando: { desde: '12-24', hasta: '12-25' }, e: '🎅', t: '¡Feliz Navidad!', s: 'Que los regalos acierten… y que nadie descubra quién era su amigo invisible.', b: { txt: 'Mis sorteos', href: '#amigos' } },
    { cuando: { desde: '12-26', hasta: '01-05' }, e: '👑', t: 'Faltan {n} {dias} para Reyes', s: '¿Aún sin carta? Haz tu lista de deseos y compártela.', cuenta: '01-06', b: { txt: 'Lista de deseos', href: '#listas' } },
    { cuando: { desde: '01-06', hasta: '01-06' }, e: '🐪', t: '¡Ya han llegado los Reyes!', s: 'Esperamos que te hayan traído lo que pedías.', b: { txt: 'Lista de deseos', href: '#listas' } },
    { cuando: { desde: '02-01', hasta: '02-13' }, e: '💘', t: 'Faltan {n} {dias} para San Valentín', s: 'Pista: una lista de deseos ayuda a acertar.', cuenta: '02-14', b: { txt: 'Lista de deseos', href: '#listas' } },
    { cuando: { desde: '04-16', hasta: '04-22' }, e: '🌹', t: 'Se acerca Sant Jordi', s: 'Un libro y una rosa. ¿Ya sabes cuál regalar?', b: { txt: 'Lista de deseos', href: '#listas' } },
    { cuando: { desde: '06-10', hasta: '06-25' }, e: '🍎', t: 'Fin de curso', s: '¿Regalo para el profe? Organizad el bote y elegid juntos.', b: { txt: 'Lista de deseos', href: '#listas' } }
  ]
};
