<script>
        const heroes = [
            { name: "MARCEL", role: "Support | Crowd Control", dur: "60%", off: "40%", diff: "80%", img: "img/maskot1.png" },
            { name: "VALENT", role: "Mage | Burst", dur: "30%", off: "90%", diff: "70%", img: "img/maskot2.png" },
            { name: "ADEMA", role: "Assassin | Agility", dur: "40%", off: "95%", diff: "90%", img: "img/maskot3.png" }
        ];

        let currentIndex = 0;

        function changeHero(direction) {
            currentIndex += direction;
            if (currentIndex < 0) currentIndex = heroes.length - 1;
            if (currentIndex >= heroes.length) currentIndex = 0;

            const h = heroes[currentIndex];
            document.getElementById("hero-name").innerText = h.name;
            document.querySelector(".hero-role").innerText = h.role;
            document.getElementById("hero-img").src = h.img;
            document.getElementById("bar-durability").style.width = h.dur;
            document.getElementById("bar-offense").style.width = h.off;
            document.getElementById("bar-difficulty").style.width = h.diff;
        }
    </script>
</body>
</html>