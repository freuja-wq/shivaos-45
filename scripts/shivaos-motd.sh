# ShivaOS 45 — Bannière terminal propre (remplace Bazzite MOTD)
# Sûre dans /etc/profile.d/ : jamais de `exit` ni `return` hors garde
if [ -t 0 ] && [ -t 1 ] && [ "${SHIVAOS_MOTD_SHOWN:-0}" != "1" ]; then
  export SHIVAOS_MOTD_SHOWN=1
  _O='\033[38;2;255;79;31m'
  _B='\033[1m'
  _D='\033[2m'
  _R='\033[0m'

  printf "\n"
  printf "  ${_O}${_B}SHIVAOS 45${_R} ${_D}— Fedora KDE Gaming (bootc)${_R}\n"
  printf "  ${_D}──────────────────────────────────────────────────────────${_R}\n"
  printf "  ${_O}shivaos-portal${_R}      Assistant graphique (Gaming, Streaming, Battle.net)\n"
  printf "  ${_O}shivaos-kernel-gui${_R}  Gestion du noyau (CachyOS BORE / officiel)\n"
  printf "  ${_O}shivaos-live${_R}        Statut live & Twitch sur shivaos.com\n"
  printf "  ${_O}fastfetch${_R}           Infos système, GPU, Vulkan & manettes\n"
  printf "  ${_O}sudo bootc upgrade${_R}  Mise à jour atomique (rollback garanti)\n"
  printf "  ${_D}──────────────────────────────────────────────────────────${_R}\n"
  printf "  ${_D}Site :${_R} https://shivaos.com   ${_D}Wiki :${_R} https://shivaos.com/wiki.html\n"
  printf "  ${_D}Discord :${_R} https://discord.gg/GcjZeYh77C\n"
  printf "\n"
  unset _O _B _D _R
fi
