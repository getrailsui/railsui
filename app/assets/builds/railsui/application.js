(() => {
  // app/javascript/controllers/railsui_anchor_controller.js
  var tippy = window.tippy;
  var railsui_anchor_controller_default = class extends Stimulus.Controller {
    static values = {
      url: String
    };
    copy(event) {
      event.preventDefault();
      navigator.clipboard.writeText(this.urlValue + `#${this.element.id}`);
    }
  };

  // node_modules/@hotwired/stimulus/dist/stimulus.js
  function camelize(value) {
    return value.replace(/(?:[_-])([a-z0-9])/g, (_, char) => char.toUpperCase());
  }
  function namespaceCamelize(value) {
    return camelize(value.replace(/--/g, "-").replace(/__/g, "_"));
  }
  function capitalize(value) {
    return value.charAt(0).toUpperCase() + value.slice(1);
  }
  function dasherize(value) {
    return value.replace(/([A-Z])/g, (_, char) => `-${char.toLowerCase()}`);
  }
  function isSomething(object) {
    return object !== null && object !== void 0;
  }
  function hasProperty(object, property) {
    return Object.prototype.hasOwnProperty.call(object, property);
  }
  function readInheritableStaticArrayValues(constructor, propertyName) {
    const ancestors = getAncestorsForConstructor(constructor);
    return Array.from(ancestors.reduce((values, constructor2) => {
      getOwnStaticArrayValues(constructor2, propertyName).forEach((name) => values.add(name));
      return values;
    }, /* @__PURE__ */ new Set()));
  }
  function readInheritableStaticObjectPairs(constructor, propertyName) {
    const ancestors = getAncestorsForConstructor(constructor);
    return ancestors.reduce((pairs, constructor2) => {
      pairs.push(...getOwnStaticObjectPairs(constructor2, propertyName));
      return pairs;
    }, []);
  }
  function getAncestorsForConstructor(constructor) {
    const ancestors = [];
    while (constructor) {
      ancestors.push(constructor);
      constructor = Object.getPrototypeOf(constructor);
    }
    return ancestors.reverse();
  }
  function getOwnStaticArrayValues(constructor, propertyName) {
    const definition = constructor[propertyName];
    return Array.isArray(definition) ? definition : [];
  }
  function getOwnStaticObjectPairs(constructor, propertyName) {
    const definition = constructor[propertyName];
    return definition ? Object.keys(definition).map((key) => [key, definition[key]]) : [];
  }
  var getOwnKeys = (() => {
    if (typeof Object.getOwnPropertySymbols == "function") {
      return (object) => [...Object.getOwnPropertyNames(object), ...Object.getOwnPropertySymbols(object)];
    } else {
      return Object.getOwnPropertyNames;
    }
  })();
  var extend = (() => {
    function extendWithReflect(constructor) {
      function extended() {
        return Reflect.construct(constructor, arguments, new.target);
      }
      extended.prototype = Object.create(constructor.prototype, {
        constructor: { value: extended }
      });
      Reflect.setPrototypeOf(extended, constructor);
      return extended;
    }
    function testReflectExtension() {
      const a = function() {
        this.a.call(this);
      };
      const b = extendWithReflect(a);
      b.prototype.a = function() {
      };
      return new b();
    }
    try {
      testReflectExtension();
      return extendWithReflect;
    } catch (error) {
      return (constructor) => class extended extends constructor {
      };
    }
  })();
  var defaultSchema = {
    controllerAttribute: "data-controller",
    actionAttribute: "data-action",
    targetAttribute: "data-target",
    targetAttributeForScope: (identifier) => `data-${identifier}-target`,
    outletAttributeForScope: (identifier, outlet) => `data-${identifier}-${outlet}-outlet`,
    keyMappings: Object.assign(Object.assign({ enter: "Enter", tab: "Tab", esc: "Escape", space: " ", up: "ArrowUp", down: "ArrowDown", left: "ArrowLeft", right: "ArrowRight", home: "Home", end: "End", page_up: "PageUp", page_down: "PageDown" }, objectFromEntries("abcdefghijklmnopqrstuvwxyz".split("").map((c) => [c, c]))), objectFromEntries("0123456789".split("").map((n) => [n, n])))
  };
  function objectFromEntries(array) {
    return array.reduce((memo, [k, v]) => Object.assign(Object.assign({}, memo), { [k]: v }), {});
  }
  function ClassPropertiesBlessing(constructor) {
    const classes = readInheritableStaticArrayValues(constructor, "classes");
    return classes.reduce((properties, classDefinition) => {
      return Object.assign(properties, propertiesForClassDefinition(classDefinition));
    }, {});
  }
  function propertiesForClassDefinition(key) {
    return {
      [`${key}Class`]: {
        get() {
          const { classes } = this;
          if (classes.has(key)) {
            return classes.get(key);
          } else {
            const attribute = classes.getAttributeName(key);
            throw new Error(`Missing attribute "${attribute}"`);
          }
        }
      },
      [`${key}Classes`]: {
        get() {
          return this.classes.getAll(key);
        }
      },
      [`has${capitalize(key)}Class`]: {
        get() {
          return this.classes.has(key);
        }
      }
    };
  }
  function OutletPropertiesBlessing(constructor) {
    const outlets = readInheritableStaticArrayValues(constructor, "outlets");
    return outlets.reduce((properties, outletDefinition) => {
      return Object.assign(properties, propertiesForOutletDefinition(outletDefinition));
    }, {});
  }
  function getOutletController(controller, element, identifier) {
    return controller.application.getControllerForElementAndIdentifier(element, identifier);
  }
  function getControllerAndEnsureConnectedScope(controller, element, outletName) {
    let outletController = getOutletController(controller, element, outletName);
    if (outletController)
      return outletController;
    controller.application.router.proposeToConnectScopeForElementAndIdentifier(element, outletName);
    outletController = getOutletController(controller, element, outletName);
    if (outletController)
      return outletController;
  }
  function propertiesForOutletDefinition(name) {
    const camelizedName = namespaceCamelize(name);
    return {
      [`${camelizedName}Outlet`]: {
        get() {
          const outletElement = this.outlets.find(name);
          const selector = this.outlets.getSelectorForOutletName(name);
          if (outletElement) {
            const outletController = getControllerAndEnsureConnectedScope(this, outletElement, name);
            if (outletController)
              return outletController;
            throw new Error(`The provided outlet element is missing an outlet controller "${name}" instance for host controller "${this.identifier}"`);
          }
          throw new Error(`Missing outlet element "${name}" for host controller "${this.identifier}". Stimulus couldn't find a matching outlet element using selector "${selector}".`);
        }
      },
      [`${camelizedName}Outlets`]: {
        get() {
          const outlets = this.outlets.findAll(name);
          if (outlets.length > 0) {
            return outlets.map((outletElement) => {
              const outletController = getControllerAndEnsureConnectedScope(this, outletElement, name);
              if (outletController)
                return outletController;
              console.warn(`The provided outlet element is missing an outlet controller "${name}" instance for host controller "${this.identifier}"`, outletElement);
            }).filter((controller) => controller);
          }
          return [];
        }
      },
      [`${camelizedName}OutletElement`]: {
        get() {
          const outletElement = this.outlets.find(name);
          const selector = this.outlets.getSelectorForOutletName(name);
          if (outletElement) {
            return outletElement;
          } else {
            throw new Error(`Missing outlet element "${name}" for host controller "${this.identifier}". Stimulus couldn't find a matching outlet element using selector "${selector}".`);
          }
        }
      },
      [`${camelizedName}OutletElements`]: {
        get() {
          return this.outlets.findAll(name);
        }
      },
      [`has${capitalize(camelizedName)}Outlet`]: {
        get() {
          return this.outlets.has(name);
        }
      }
    };
  }
  function TargetPropertiesBlessing(constructor) {
    const targets = readInheritableStaticArrayValues(constructor, "targets");
    return targets.reduce((properties, targetDefinition) => {
      return Object.assign(properties, propertiesForTargetDefinition(targetDefinition));
    }, {});
  }
  function propertiesForTargetDefinition(name) {
    return {
      [`${name}Target`]: {
        get() {
          const target = this.targets.find(name);
          if (target) {
            return target;
          } else {
            throw new Error(`Missing target element "${name}" for "${this.identifier}" controller`);
          }
        }
      },
      [`${name}Targets`]: {
        get() {
          return this.targets.findAll(name);
        }
      },
      [`has${capitalize(name)}Target`]: {
        get() {
          return this.targets.has(name);
        }
      }
    };
  }
  function ValuePropertiesBlessing(constructor) {
    const valueDefinitionPairs = readInheritableStaticObjectPairs(constructor, "values");
    const propertyDescriptorMap = {
      valueDescriptorMap: {
        get() {
          return valueDefinitionPairs.reduce((result, valueDefinitionPair) => {
            const valueDescriptor = parseValueDefinitionPair(valueDefinitionPair, this.identifier);
            const attributeName = this.data.getAttributeNameForKey(valueDescriptor.key);
            return Object.assign(result, { [attributeName]: valueDescriptor });
          }, {});
        }
      }
    };
    return valueDefinitionPairs.reduce((properties, valueDefinitionPair) => {
      return Object.assign(properties, propertiesForValueDefinitionPair(valueDefinitionPair));
    }, propertyDescriptorMap);
  }
  function propertiesForValueDefinitionPair(valueDefinitionPair, controller) {
    const definition = parseValueDefinitionPair(valueDefinitionPair, controller);
    const { key, name, reader: read, writer: write } = definition;
    return {
      [name]: {
        get() {
          const value = this.data.get(key);
          if (value !== null) {
            return read(value);
          } else {
            return definition.defaultValue;
          }
        },
        set(value) {
          if (value === void 0) {
            this.data.delete(key);
          } else {
            this.data.set(key, write(value));
          }
        }
      },
      [`has${capitalize(name)}`]: {
        get() {
          return this.data.has(key) || definition.hasCustomDefaultValue;
        }
      }
    };
  }
  function parseValueDefinitionPair([token, typeDefinition], controller) {
    return valueDescriptorForTokenAndTypeDefinition({
      controller,
      token,
      typeDefinition
    });
  }
  function parseValueTypeConstant(constant) {
    switch (constant) {
      case Array:
        return "array";
      case Boolean:
        return "boolean";
      case Number:
        return "number";
      case Object:
        return "object";
      case String:
        return "string";
    }
  }
  function parseValueTypeDefault(defaultValue) {
    switch (typeof defaultValue) {
      case "boolean":
        return "boolean";
      case "number":
        return "number";
      case "string":
        return "string";
    }
    if (Array.isArray(defaultValue))
      return "array";
    if (Object.prototype.toString.call(defaultValue) === "[object Object]")
      return "object";
  }
  function parseValueTypeObject(payload) {
    const { controller, token, typeObject } = payload;
    const hasType = isSomething(typeObject.type);
    const hasDefault = isSomething(typeObject.default);
    const fullObject = hasType && hasDefault;
    const onlyType = hasType && !hasDefault;
    const onlyDefault = !hasType && hasDefault;
    const typeFromObject = parseValueTypeConstant(typeObject.type);
    const typeFromDefaultValue = parseValueTypeDefault(payload.typeObject.default);
    if (onlyType)
      return typeFromObject;
    if (onlyDefault)
      return typeFromDefaultValue;
    if (typeFromObject !== typeFromDefaultValue) {
      const propertyPath = controller ? `${controller}.${token}` : token;
      throw new Error(`The specified default value for the Stimulus Value "${propertyPath}" must match the defined type "${typeFromObject}". The provided default value of "${typeObject.default}" is of type "${typeFromDefaultValue}".`);
    }
    if (fullObject)
      return typeFromObject;
  }
  function parseValueTypeDefinition(payload) {
    const { controller, token, typeDefinition } = payload;
    const typeObject = { controller, token, typeObject: typeDefinition };
    const typeFromObject = parseValueTypeObject(typeObject);
    const typeFromDefaultValue = parseValueTypeDefault(typeDefinition);
    const typeFromConstant = parseValueTypeConstant(typeDefinition);
    const type = typeFromObject || typeFromDefaultValue || typeFromConstant;
    if (type)
      return type;
    const propertyPath = controller ? `${controller}.${typeDefinition}` : token;
    throw new Error(`Unknown value type "${propertyPath}" for "${token}" value`);
  }
  function defaultValueForDefinition(typeDefinition) {
    const constant = parseValueTypeConstant(typeDefinition);
    if (constant)
      return defaultValuesByType[constant];
    const hasDefault = hasProperty(typeDefinition, "default");
    const hasType = hasProperty(typeDefinition, "type");
    const typeObject = typeDefinition;
    if (hasDefault)
      return typeObject.default;
    if (hasType) {
      const { type } = typeObject;
      const constantFromType = parseValueTypeConstant(type);
      if (constantFromType)
        return defaultValuesByType[constantFromType];
    }
    return typeDefinition;
  }
  function valueDescriptorForTokenAndTypeDefinition(payload) {
    const { token, typeDefinition } = payload;
    const key = `${dasherize(token)}-value`;
    const type = parseValueTypeDefinition(payload);
    return {
      type,
      key,
      name: camelize(key),
      get defaultValue() {
        return defaultValueForDefinition(typeDefinition);
      },
      get hasCustomDefaultValue() {
        return parseValueTypeDefault(typeDefinition) !== void 0;
      },
      reader: readers[type],
      writer: writers[type] || writers.default
    };
  }
  var defaultValuesByType = {
    get array() {
      return [];
    },
    boolean: false,
    number: 0,
    get object() {
      return {};
    },
    string: ""
  };
  var readers = {
    array(value) {
      const array = JSON.parse(value);
      if (!Array.isArray(array)) {
        throw new TypeError(`expected value of type "array" but instead got value "${value}" of type "${parseValueTypeDefault(array)}"`);
      }
      return array;
    },
    boolean(value) {
      return !(value == "0" || String(value).toLowerCase() == "false");
    },
    number(value) {
      return Number(value.replace(/_/g, ""));
    },
    object(value) {
      const object = JSON.parse(value);
      if (object === null || typeof object != "object" || Array.isArray(object)) {
        throw new TypeError(`expected value of type "object" but instead got value "${value}" of type "${parseValueTypeDefault(object)}"`);
      }
      return object;
    },
    string(value) {
      return value;
    }
  };
  var writers = {
    default: writeString,
    array: writeJSON,
    object: writeJSON
  };
  function writeJSON(value) {
    return JSON.stringify(value);
  }
  function writeString(value) {
    return `${value}`;
  }
  var Controller = class {
    constructor(context) {
      this.context = context;
    }
    static get shouldLoad() {
      return true;
    }
    static afterLoad(_identifier, _application) {
      return;
    }
    get application() {
      return this.context.application;
    }
    get scope() {
      return this.context.scope;
    }
    get element() {
      return this.scope.element;
    }
    get identifier() {
      return this.scope.identifier;
    }
    get targets() {
      return this.scope.targets;
    }
    get outlets() {
      return this.scope.outlets;
    }
    get classes() {
      return this.scope.classes;
    }
    get data() {
      return this.scope.data;
    }
    initialize() {
    }
    connect() {
    }
    disconnect() {
    }
    dispatch(eventName, { target = this.element, detail = {}, prefix = this.identifier, bubbles = true, cancelable = true } = {}) {
      const type = prefix ? `${prefix}:${eventName}` : eventName;
      const event = new CustomEvent(type, { detail, bubbles, cancelable });
      target.dispatchEvent(event);
      return event;
    }
  };
  Controller.blessings = [
    ClassPropertiesBlessing,
    TargetPropertiesBlessing,
    ValuePropertiesBlessing,
    OutletPropertiesBlessing
  ];
  Controller.targets = [];
  Controller.outlets = [];
  Controller.values = {};

  // app/javascript/controllers/railsui_configuration_controller.js
  var railsui_configuration_controller_default = class extends Stimulus.Controller {
    static targets = ["submit", "submitContainer", "saving"];
    initialize() {
      const urlParams = new URLSearchParams(window.location.search);
      if (urlParams.get("update") === "true") {
        setTimeout(() => {
          this.removeURLParameter("update");
          window.location.reload();
        }, 3e3);
      }
    }
    connect() {
      this.toggleLoader();
    }
    saveChanges(event) {
      event.preventDefault();
      this.savingTarget.classList.add("config-loader--active");
      document.body.classList.add("overflow-hidden");
      this.submitTarget.setAttribute("disabled", true);
      this.element.submit();
    }
    toggleLoader() {
      this.savingTarget.classList.remove("config-loader--active");
      document.body.classList.remove("overflow-hidden");
    }
    removeURLParameter(param) {
      const url = new URL(window.location.href);
      url.searchParams.delete(param);
      window.history.replaceState({}, "", url);
    }
  };

  // app/javascript/controllers/railsui_code_controller.js
  var hljs = window.hljs;
  var railsui_code_controller_default = class extends Stimulus.Controller {
    static targets = ["snippet"];
    connect() {
      this.snippetTargets.forEach((el) => {
        hljs.highlightElement(el);
      });
    }
  };

  // app/javascript/controllers/railsui_canvas_controller.js
  var railsui_canvas_controller_default = class extends Stimulus.Controller {
    connect() {
      if (this.element) {
        var c = this.element, ctx = c.getContext("2d"), cw = c.width = window.innerWidth, ch = c.height = window.innerHeight, points = [], tick = 0, opt = {
          count: 5,
          range: {
            x: 40,
            y: 80
          },
          duration: {
            min: 40,
            max: 100
          },
          thickness: 0,
          strokeColor: "transparent",
          level: 0.65,
          curved: true
        }, rand = function(min, max) {
          return Math.floor(Math.random() * (max - min + 1) + min);
        }, ease = function(t, b, c2, d) {
          if ((t /= d / 2) < 1) return c2 / 2 * t * t + b;
          return -c2 / 2 * (--t * (t - 2) - 1) + b;
        };
        ctx.lineJoin = "round";
        ctx.lineWidth = opt.thickness;
        ctx.strokeStyle = opt.strokeColor;
        var Point = function(config) {
          this.anchorX = config.x;
          this.anchorY = config.y;
          this.x = config.x;
          this.y = config.y;
          this.setTarget();
        };
        Point.prototype.setTarget = function() {
          this.initialX = this.x;
          this.initialY = this.y;
          this.targetX = this.anchorX + rand(0, opt.range.x * 2) - opt.range.x;
          this.targetY = this.anchorY + rand(0, opt.range.y * 2) - opt.range.y;
          this.tick = 0;
          this.duration = rand(opt.duration.min, opt.duration.max);
        };
        Point.prototype.update = function() {
          var dx = this.targetX - this.x;
          var dy = this.targetY - this.y;
          var dist = Math.sqrt(dx * dx + dy * dy);
          if (Math.abs(dist) <= 0) {
            this.setTarget();
          } else {
            var t = this.tick;
            var b = this.initialY;
            var c2 = this.targetY - this.initialY;
            var d = this.duration;
            this.y = ease(t, b, c2, d);
            b = this.initialX;
            c2 = this.targetX - this.initialX;
            d = this.duration;
            this.x = ease(t, b, c2, d);
            this.tick++;
          }
        };
        Point.prototype.render = function() {
          ctx.beginPath();
          ctx.arc(this.x, this.y, 3, 0, Math.PI * 2, false);
          ctx.fillStyle = "#000";
          ctx.fill();
        };
        var updatePoints = function() {
          var i2 = points.length;
          while (i2--) {
            points[i2].update();
          }
        };
        var renderPoints = function() {
          var i2 = points.length;
          while (i2--) {
            points[i2].render();
          }
        };
        var renderShape = function() {
          ctx.beginPath();
          var pointCount = points.length;
          ctx.moveTo(points[0].x, points[0].y);
          var i2;
          for (i2 = 0; i2 < pointCount - 1; i2++) {
            var c2 = (points[i2].x + points[i2 + 1].x) / 2;
            var d = (points[i2].y + points[i2 + 1].y) / 2;
            ctx.quadraticCurveTo(points[i2].x, points[i2].y, c2, d);
          }
          ctx.lineTo(-opt.range.x - opt.thickness, ch + opt.thickness);
          ctx.lineTo(cw + opt.range.x + opt.thickness, ch + opt.thickness);
          ctx.closePath();
          var gradient = ctx.createLinearGradient(20, 300, 240, 0);
          gradient.addColorStop(1, "#27272a");
          gradient.addColorStop(0.05, "#18181b");
          ctx.fillStyle = gradient;
          ctx.fill();
          ctx.stroke();
        };
        var clear = function() {
          ctx.clearRect(0, 0, cw, ch);
        };
        var loop = function() {
          window.requestAnimFrame(loop, c);
          tick++;
          clear();
          updatePoints();
          renderShape();
        };
        var i = opt.count + 2;
        var spacing = (cw + opt.range.x * 2) / (opt.count - 1);
        while (i--) {
          points.push(
            new Point({
              x: spacing * (i - 1) - opt.range.x,
              y: ch - ch * opt.level
            })
          );
        }
        window.requestAnimFrame = (function() {
          return window.requestAnimationFrame || window.webkitRequestAnimationFrame || window.mozRequestAnimationFrame || window.oRequestAnimationFrame || window.msRequestAnimationFrame || function(a) {
            window.setTimeout(a, 1e3 / 60);
          };
        })();
        loop();
      }
    }
  };

  // app/javascript/controllers/railsui_dialog_controller.js
  var railsui_dialog_controller_default = class extends Stimulus.Controller {
    static targets = ["dialog", "button", "cancel"];
    launch(event) {
      event.preventDefault();
      this.dialogTarget.showModal();
    }
    cancel(event) {
      event.preventDefault();
      this.dialogTarget.close();
    }
    perform() {
      this.buttonTarget.textContent = "Processing...";
      this.buttonTarget.classList.add("opacity-50", "pointer-events-none");
      this.cancelTarget.classList.add("hidden");
    }
  };

  // app/javascript/controllers/railsui_flash_controller.js
  var railsui_flash_controller_default = class extends Stimulus.Controller {
    connect() {
      if (this.element) {
        setTimeout(() => {
          this.element.remove();
        }, 4e3);
      }
    }
  };

  // app/javascript/controllers/railsui_helper_controller.js
  var railsui_helper_controller_default = class extends Stimulus.Controller {
    static targets = ["extension"];
    static values = {
      path: String,
      url: String
    };
    togglePath(event) {
      event.preventDefault();
      this.extensionTargets.forEach((t) => {
        t.textContent = this.pathValue;
      });
    }
    toggleUrl(event) {
      event.preventDefault();
      this.extensionTargets.forEach((t) => {
        t.textContent = this.urlValue;
      });
    }
  };

  // app/javascript/controllers/railsui_nav_controller.js
  var { useTransition } = window.StimulusUse;
  var railsui_nav_controller_default = class extends Stimulus.Controller {
    static targets = ["nav", "menuBars", "menuCross"];
    connect() {
      useTransition(this, {
        element: this.navTarget
      });
    }
    toggle() {
      this.toggleTransition();
      this.swapIcon();
    }
    disconnect() {
      this.leave();
    }
    swapIcon() {
      this.menuBarsTarget.classList.toggle("hidden");
      this.menuCrossTarget.classList.toggle("hidden");
    }
  };

  // app/javascript/controllers/railsui_prevent_controller.js
  var railsui_prevent_controller_default = class extends Stimulus.Controller {
    prevent(event) {
      event.preventDefault();
    }
  };

  // app/javascript/controllers/railsui_scroll_controller.js
  var railsui_scroll_controller_default = class extends Stimulus.Controller {
    static targets = ["scrollitem", "launcher"];
    connect() {
      if (this.hasScrollitemTarget) {
        let scrollpos = localStorage.getItem("scrollpos");
        if (scrollpos) this.scrollitemTarget.scrollTo(0, scrollpos);
        window.onbeforeunload = () => {
          localStorage.setItem("scrollpos", this.scrollitemTarget.scrollTop);
        };
      }
      if (this.hasLauncherTarget) {
        window.addEventListener("scroll", () => {
          if (window.scrollY >= 800) {
            this.launcherTarget.classList.remove("hidden");
          } else {
            this.launcherTarget.classList.add("hidden");
          }
        });
      }
    }
    scrollToTop(event) {
      event.preventDefault();
      window.scrollTo({ top: 0, behavior: "smooth" });
    }
  };

  // app/javascript/controllers/railsui_scroll_spy_controller.js
  var railsui_scroll_spy_controller_default = class extends Stimulus.Controller {
    static targets = ["link", "scrollContainer"];
    static values = {
      activeClass: String,
      inactiveClass: String
    };
    connect() {
      if (this.hasScrollContainerTarget) {
        this.scrollHandler = this.scrollHandler.bind(this);
        this.scrollContainerTarget.addEventListener("scroll", this.scrollHandler);
      }
    }
    disconnect() {
      this.scrollContainerTarget.removeEventListener("scroll", this.scrollHandler);
    }
    scrollHandler() {
      const scrollPosition = this.scrollContainerTarget.scrollTop;
      this.linkTargets.forEach((link) => {
        const targetId = link.getAttribute("href");
        if (!targetId) {
          return;
        }
        const targetElement = document.querySelector(targetId);
        if (targetElement) {
          const targetPosition = targetElement.offsetTop;
          const targetHeight = targetElement.offsetHeight;
          if (scrollPosition >= targetPosition && scrollPosition < targetPosition + targetHeight) {
            this.activateLink(link);
          } else {
            this.deactivateLink(link);
          }
        }
      });
    }
    activateLink(link) {
      const activeClasses = this.activeClassValue.split(" ");
      activeClasses.forEach((className) => {
        link.classList.add(className);
      });
      const inactiveClasses = this.inactiveClassValue.split(" ");
      inactiveClasses.forEach((className) => {
        link.classList.remove(className);
      });
    }
    deactivateLink(link) {
      const activeClasses = this.activeClassValue.split(" ");
      activeClasses.forEach((className) => {
        link.classList.remove(className);
      });
      const inactiveClasses = this.inactiveClassValue.split(" ");
      inactiveClasses.forEach((className) => {
        link.classList.add(className);
      });
    }
  };

  // app/javascript/controllers/railsui_search_controller.js
  var railsui_search_controller_default = class extends Stimulus.Controller {
    static targets = ["result", "form", "resultList"];
    currentResults = this.resultListTarget.innerHTML;
    search(event) {
      this.filterList(event);
    }
    clear(event) {
      event.target.value = "";
      this._resetList();
    }
    filterList(event) {
      this.resultTargets.forEach((result) => {
        if (result.dataset.searchRouteValue.includes(event.target.value)) {
          result.style.cssText = "display: block !important";
        } else {
          result.style.cssText = "display: none !important";
        }
      });
    }
    _resetList() {
      this.resultListTarget.innerHTML = this.currentResults;
    }
  };

  // app/javascript/controllers/railsui_smooth_controller.js
  var railsui_smooth_controller_default = class extends Stimulus.Controller {
    scroll(event) {
      event.preventDefault();
      const target = document.querySelector(event.currentTarget.hash);
      if (target) {
        target.scrollIntoView({ behavior: "smooth" });
        const href = event.currentTarget.getAttribute("href");
        if (href) {
          history.pushState({}, "", href);
        }
      }
    }
  };

  // app/javascript/controllers/railsui_snippet_controller.js
  var railsui_snippet_controller_default = class extends Stimulus.Controller {
    static targets = ["preview", "previewBtn", "code", "codeBtn"];
    ACTIVE_CLASSES = [
      "bg-white",
      "px-3",
      "py-1.5",
      "rounded-md",
      "shadow",
      "flex",
      "items-center",
      "justify-center",
      "gap-2",
      "text-[13px]",
      "font-semibold",
      "focus:ring-4",
      "focus:ring-blue-600",
      "group",
      "dark:bg-neutral-800/90",
      "dark:text-neutral-100",
      "dark:focus:ring-blue-600/50",
      "dark:text-neutral-300"
    ];
    INACTIVE_CLASSES = [
      "bg-transparent",
      "px-3",
      "py-1.5",
      "rounded-md",
      "shadow-none",
      "flex",
      "items-center",
      "justify-center",
      "gap-2",
      "text-[13px]",
      "font-semibold",
      "dark:text-neutral-300"
    ];
    togglePreview(event) {
      event.preventDefault();
      this.toggle("preview");
    }
    toggleCode(event) {
      event.preventDefault();
      this.toggle("code");
    }
    toggle(target) {
      const activeClasses = this.ACTIVE_CLASSES;
      const inactiveClasses = this.INACTIVE_CLASSES;
      if (target === "preview") {
        if (!this.previewTarget.classList.contains("hidden")) {
          return;
        }
        this.previewTarget.classList.toggle("hidden");
        this.codeTarget.classList.add("hidden");
        this.previewBtnTarget.className = "";
        this.codeBtnTarget.className = "";
        activeClasses.forEach((cls) => this.previewBtnTarget.classList.add(cls));
        inactiveClasses.forEach((cls) => this.codeBtnTarget.classList.add(cls));
      } else if (target === "code") {
        if (!this.codeTarget.classList.contains("hidden")) {
          return;
        }
        this.codeTarget.classList.toggle("hidden");
        this.previewTarget.classList.add("hidden");
        this.previewBtnTarget.className = "";
        this.codeBtnTarget.className = "";
        activeClasses.forEach((cls) => this.codeBtnTarget.classList.add(cls));
        inactiveClasses.forEach((cls) => this.previewBtnTarget.classList.add(cls));
      }
    }
  };

  // app/javascript/controllers/railsui_pages_controller.js
  var railsui_pages_controller_default = class extends Stimulus.Controller {
    static targets = ["checkbox"];
    checkAll() {
      const checkAllCheckbox = this.checkboxTargets[0];
      const checkboxes = this.checkboxTargets.slice(1);
      checkboxes.forEach((checkbox) => {
        checkbox.checked = !checkbox.checked;
      });
      checkAllCheckbox.checked = checkboxes.every((checkbox) => checkbox.checked);
    }
  };

  // app/javascript/controllers/railsui_loading_controller.js
  var railsui_loading_controller_default = class extends Stimulus.Controller {
    static targets = ["content", "saving"];
    static values = {
      label: { type: String, default: "Loading..." }
    };
    initialize() {
      const urlParams = new URLSearchParams(window.location.search);
      if (urlParams.get("update") === "true") {
        setTimeout(() => {
          this.removeURLParameter("update");
          window.location.reload();
        }, 3e3);
      }
    }
    start() {
      this.contentTarget.innerHTML = this.labelValue;
      this.savingTarget.classList.add("config-loader--active");
      document.body.classList.add("overflow-hidden");
    }
    connect() {
      this.toggleLoader();
    }
    toggleLoader() {
      this.savingTarget.classList.remove("config-loader--active");
      document.body.classList.remove("overflow-hidden");
    }
    removeURLParameter(param) {
      const url = new URL(window.location.href);
      url.searchParams.delete(param);
      window.history.replaceState({}, "", url);
    }
  };

  // app/javascript/controllers/index.js
  var application = window.Stimulus;
  application.register("railsui-anchor", railsui_anchor_controller_default);
  application.register("railsui-configuration", railsui_configuration_controller_default);
  application.register("railsui-code", railsui_code_controller_default);
  application.register("railsui-canvas", railsui_canvas_controller_default);
  application.register("railsui-dialog", railsui_dialog_controller_default);
  application.register("railsui-flash", railsui_flash_controller_default);
  application.register("railsui-helper", railsui_helper_controller_default);
  application.register("railsui-nav", railsui_nav_controller_default);
  application.register("railsui-prevent", railsui_prevent_controller_default);
  application.register("railsui-scroll", railsui_scroll_controller_default);
  application.register("railsui-scroll-spy", railsui_scroll_spy_controller_default);
  application.register("railsui-search", railsui_search_controller_default);
  application.register("railsui-smooth", railsui_smooth_controller_default);
  application.register("railsui-snippet", railsui_snippet_controller_default);
  application.register("railsui-pages", railsui_pages_controller_default);
  application.register("railsui-loading", railsui_loading_controller_default);
})();
//# sourceMappingURL=application.js.map
