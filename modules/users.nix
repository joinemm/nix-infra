{ lib, config, ... }:
{
  imports = [
    (lib.mkAliasOptionModule [ "users" "default" ] [ "users" "users" config.owner ])
  ];

  options = {
    owner = lib.mkOption {
      type = lib.types.str;
      default = "joonas";
    };
  };

  config = {
    users.users.${config.owner} = {
      isNormalUser = true;
      useDefaultShell = true;
      initialHashedPassword = "$y$j9T$KyBnHLJFeVfuTfXyr.PkK.$AI..EcHtj.5x5v4puNb2Gn7iYzmQPSgv2hh7zz6zuz0";
      description = "Joonas Rautiola";
      extraGroups = [
        "wheel"
        "input"
        "dialout"
        "networkmanager"
        "adbusers"
      ]
      ++ lib.optional config.virtualisation.docker.enable "docker";
      openssh.authorizedKeys.keys = [
        # "ssh-ed25519 AAAAC3NzaC1lZDI1NTE5AAAAIGlFqSQFoSSuAS1IjmWBFXie329I5Aqf71QhVOnLTBG+ joonas@athens" # Laptop
        # "ssh-ed25519 AAAAC3NzaC1lZDI1NTE5AAAAIB3h/Aj66ndKFtqpQ8H53tE9KbbO0obThC0qbQQKFQRr joonas@rome" # Desktop
        "ssh-ed25519 AAAAC3NzaC1lZDI1NTE5AAAAIC0ONtbWZD6fMDQNWSiKLBUlkxJAVQ36jf3LbVEbba4M u0_a224@localhost" # Pixel 8

        "ssh-mldsa44-ed25519 AAAAE3NzaC1tbGRzYTQ0LWVkMjU1MTkAAAVAatnqC+DSnOL9pAjui3boI5UCGj14yl//gyLxKXIdaHYpzNy1mvUvKTQfPxCxaPZ05zvJKo/0piKhdOMWcsIq8u6J0hqyozRlvRc5kLeO4lULhaBkc7owuHh4V2koYY5SgAa2u2WeWOogxSyjzAp9oWFCHd9Uid5129Jbac4obBB+AzXZyBkvreWD2TmWmYr0T2hons08Gu5iHO8tEobr6au60un0rW9FMpLOGHVXLOcyoJ+NsMUtEZcpq9ncsZBsmfLmOBGUQl/2ZiF6GP+wmSLdVGftpY7G5P1FyUocfI/KlPcibhRU1QJ/QeU4U3FRN/9tpfO7JHLIy7WI2KOwKcermjJPgUAPjsKexHP7O4bFYUoYAX3pHj+AwGu69+/YGzN37iYtLCW4aT+2kMEjPAKWxOMXINlb2ShaDSq8OJ3uEieUbWBfAOC2zwjWgkLxfd44+3u6ilumBi8Gsfz1tcI2t5sMfotvC+9/7vkGo6xWuSjVTwyeWYiJLL80jVvaALvSosSyxFCUNFCbkxgnMsOmxGcPZxM3xWfadOIOLxC9O1EeZu+lnDewsvVFs4nOS6UvMESKj0QPk8HmzgKHOESoL85MO0dPiHijur9DXQzopVwr4UDC5y/7+IKnezKj8oWrFGHWVz9ynaQLCXJZBs6/fl7TDzIPsvExcqxcfIdrX0wsxTKN71k6X4+gFvOBFq8uiOAhIj7wxwwwcO3tfIQzqAtRO2RvOOFkPfQOCJyILuFbcC5FxnCLAGtEFgy/oeZPQENSS/QBojidaLR4llui5eVUvbNYdcIgdLXlZ/NeXmmiM2n+xPCPImDZhjqoHtGnSLCvQ36Ax4PwdXPwwqXp4srPfGIg50mJDyOH+EKAQy9XnwHuukAP1AOFU9CB7KWu7D9atf1mjIFA2LsqT1A5YkIFdq1vhmMNGciKS+3CaHfdYM3sVtTUh+kaHUvPDd80dY+t/XJKSnJsCtEYJc61+74h6NC3UDQ/SHm70k1VWsXPvuXhdmaA7uaqMPtJua8rJHLEeMVK8UTAAwR4DdhTWwHn+yJeC9Uw+kG92SMms97fQTIpA4GOr236+ZeEWU3k9m38aBsU6hQ1trDfX3WjHmO/HQeLvW0xZJTCl+qtKexcisyFhMKyLFIHdHfAA5A4tiej8m8Ns8mLwYbb0aO2UVDU55up4RwvZJsoS6PPCkZyYSeMv/5upIUDKuThJcDuJ1gIpPKZW4/nQ6os9VcgfeWBVU40RCwEN2gbTj1IjyYmlQ2Xvor+5XGh57H0dTFImT1Cacl27tXTF0zODRJwy/9iMr58jqbzTFBRPRm2/Y/OjwAqw+dBM35qMWReia81fZeWFINwjxFB6kBAoM83nW2TBzgiWH+2MazDk8gFyjKH9Tsrem2MYVI4R7/Lz/U49GQCElcwyD5gjtv4bqD/G4OWT2E13xc0HitFVMxlWds2/xuju44shb8atfIzsFlmOZYfbp4y8KcrRwkBJzblCfS7w2Ip4EDxetFX61lPgfi7rdpuhH+7uJ/HVS4NW+unaBvIC9s81yyzApM4ED0pxZjjaTN7C8WhZo5yERy23YkAex26EiDZDWppROpb3aG5+n8jfyJ9+2D5KDwddOs+sZAxJChBH0w/lyUtVmPDlRsJdADfHiJj08DvrBZRjL2sehdOCYK5I5tZmr6QMGXQgLXCn1jWXT4C1qrjHgUx0yeWWEbM25/bYqqlDhDEd/BVXJuKo77gRN11NwpBsvF9nyHTaSkVEjEbC1G7eucx5nVNAOGbbsLF0T8/0Z/Z joonas@cobalt"
        "ssh-mldsa44-ed25519 AAAAE3NzaC1tbGRzYTQ0LWVkMjU1MTkAAAVA46DFiuuAHQS2lkdSDY3vgSvK2H+iYpO1SnYkjKm5lXiCWuAjIEOL9eyWwM5BEi5vpyqYJq024ZS4Hll3+0IVFvuAjb3S7Qcrrxj0ozIOW7wHcLOY+S7N7E6MVYvWDLaZLH2yJmzh+yFG9Y4sE6IXvF+h+XAWYU7rNzv444UHNklzxRNl4CG17dOiHuFOJnsDV2A2jlbcXJfWtN5dPYJH+SS4mvmjiaKdjgjKKKoKuZN8WutA4o7FTg0OsrVQ4JZg5i8pvoecovqnWxg3mAnKUZFqOdrXYaYmHFvAMg1OGOalOpCDNPqiFvne7bLRY6oSxuvXIz5OpVg+Q6b/EvJJK0SoQly4eItVBhN1fizwZYSjW0oRqTOLzN55D/86mJsL5BT4vFnIrApRS5AasO1wCzRoJCo79bJMhLqqvyRc4eMMMPAuJovm8bE6Hi3Momz6IBsaR23Ro1QVo7Z337LCllYvdo5fHo1gXmvvSmUKpXxbTrrxe00K9JbIQp8HCsJESYYls5noUf7hW4On3dtibpZ22mNKFw8GLTPfubjAGfOb9F+0J47Q3/6G8hxc9sQUJh6RPymr0j4AXumkNUoMie3SIkYv5vqjcjURdz7T/ichtAtYDWlXTC31diVUxxhqrBC3gnynb9slRcsCRQH90FxAQbtSiQFNHZu8uKrX3qDXJD67nutwVdyzOomikhftNcDtLhE7jdwK8N4X4g5wcyyClGwWX08zIhbz/tmuNKaCDKpCLDt26giPTGJRFE5Cl5RMRaY8objp49qQCFcDNc826D+itsI+66VbAFmup+GmOrtXHeB8e/OSZ+TUAtuSg4bAc8We+wfs0wGUxIdKUwZZVLSITe/Ip2ekUfpV/IcpU8nXr6U10C6te+sIFYBSBbF2SrTxlm3Aocw5hXXsvRli8VkxDzKx6EURpP3TY9ucy5Q+kdG/Z3GuA1OY0rEN9jfHHx1aOO+qUGoVqUPis3K/1D379SDlYUF4vHTV24Bkv9H/+gqydxdwVpnwFpVFjdqxBt7Ru+SMI8ZxyXdPRZqlc35vIyTAz40/uEebkz8W+Ig4CHPoflGnCqUEMWWFvdRx9HpxXFPpeyw9ynfS9I+sgXEqgWp2QLrfGtGZ4sqZUHQNOpEMarDYb35ZQcpIcCddqVGKvo5p+oQwRBUdQ1D5JcVTVBQkbh8e/HN6qPXZ3WmxJJps/m4+rnS7aVddv/29JY5jqNBycHH5T3RBKnK9CTCXeBw85k9Jkz0BYAtvbS3X5L7+DHLQ3Scr28aPjFOPrazFSJMqbILFXQfNecATpF0P78styGs79e6bnoX71U5oSy8a6O5+ZNAkXmK+RzQQJiBdKEE6A0SvqSOT2Gi9dNH8s/SLidC1UxEu5AKyREVbGZSfd35m9zmxl1opFa/KMxAc+/9hrjV0w0HY7ifHnO41b3/2fsdRo4lHFp6CDluMWSAZsMaryWnHQfbJUcJBW90TOD9r9DEHEGyaVqYr5LVBMMXg+AMappiv8cM6rCIJfemVZEWDXL04WgXsBzERvjKQ5zt4cQQgQuzLXjWEfvtd0pr3YkkSYnd4ilWtYtulTNFJeAfKe/RpAhMIlt0Egu0sIoLMPJWIFVJz9vLKx95Tg8zTrQYs0VzDKUMb9V2t/dIiRh/kvtdkVEOBVhw7TlHs3HOr3GRVQRpDc34E4KupMhWO2M8VtYIFUFpnpoNS9vbr8qVrvm1ma8v2E9HS54OVsVN1dSvEGpVvjJtOabDlFkcE+RH3TDZrRBhga2LPT9hePibnp8+wAvd9 joonas@carbon"
      ];
    };
  };
}
